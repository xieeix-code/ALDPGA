function report = verify_stage2_stats()
% VERIFY_STAGE2_STATS  Pure-CSV regression test suite for Stage 2 Commit 1.
%
%   Verifies all tracked summary CSVs, statistical tests, and analysis
%   helpers without requiring archived MAT files, third-party baselines,
%   or CEC C++/input_data files:
%     1. 20 CEC summary CSVs (3,600 values) + manifest.csv schema & integrity.
%     2. 3 rebuilt engineering summary CSVs (full precision + 220/220 paper
%        3-decimal match + DE mean typo rejection + unrounded top-3 ranking).
%     3. Pure-CSV Wilcoxon/Friedman/post-hoc reproduction of published tables.
%     4. Pure-CSV order-of-magnitude comparison + zero/tie/threshold edge tests.
%     5. Analysis helpers (LaTeX table export, offscreen boxplot & engineering
%        convergence plot fixing 2022 title and VO/ALDPGA color collision).
%
%   Logs are written to outputs/verify_stage2_stats_log.txt (ignored by Git).

    thisDir = fileparts(mfilename('fullpath'));
    rootDir = fileparts(thisDir);
    outDir = fullfile(rootDir, 'outputs');
    if ~isfolder(outDir)
        mkdir(outDir);
    end
    logFile = fullfile(outDir, 'verify_stage2_stats_log.txt');
    fid = fopen(logFile, 'w', 'n', 'UTF-8');
    if fid == -1
        error('ALDPGA:LogOpenFailed', 'Cannot open log file: %s', logFile);
    end
    cleanupLog = onCleanup(@() fclose(fid));

    lines = {};
    function logMsg(fmt, varargin)
        msg = sprintf(fmt, varargin{:});
        fprintf('%s\n', msg);
        fprintf(fid, '%s\n', msg);
        lines{end+1} = msg; %#ok<AGROW>
    end

    passed = true;
    failures = {};
    function check(cond, label)
        if cond
            logMsg('[PASS] %s', label);
        else
            passed = false;
            failures{end+1} = label; %#ok<AGROW>
            logMsg('[FAIL] %s', label);
        end
    end

    origPath = path;
    cleanupPath = onCleanup(@() path(origPath)); %#ok<NASGU>

    try
        addpath(fullfile(rootDir, 'experiments', 'statistics', 'wilcoxon_friedman'), '-begin');
        addpath(fullfile(rootDir, 'experiments', 'statistics', 'order_of_magnitude'), '-begin');
        addpath(fullfile(rootDir, 'analysis'), '-begin');

        logMsg('=== ALDPGA Stage 2 Commit 1 Verification (Pure CSV) ===');
        logMsg('Timestamp      : %s', char(datetime('now', 'Format', 'yyyy-MM-dd HH:mm:ss')));
        logMsg('MATLAB version : %s (%s)', version, computer);

        expectedAlgs = {'GWO', 'TOC', 'PSO', 'GA', 'DE', 'RIME', 'SAO', 'VO', 'PGA', 'ALDPGA'};
        expectedCecCols = [{'Func'}, expectedAlgs];

        % -----------------------------------------------------------------
        % 1. Verify 20 CEC summary CSVs (3,600 values) + manifest.csv
        % -----------------------------------------------------------------
        cecDir = fullfile(rootDir, 'results', 'summary', 'cec');
        manifest = readtable(fullfile(cecDir, 'manifest.csv'), 'TextType', 'string');
        check(height(manifest) == 20, 'CEC manifest lists all 20 summary CSVs');

        cecGroups = { ...
            'cec2017_50d',  ["F1", "F" + string(3:30)]; ...
            'cec2017_100d', ["F1", "F" + string(3:30)]; ...
            'cec2020_50d',  "F" + string(1:10); ...
            'cec2020_100d', "F" + string(1:10); ...
            'cec2022_20d',  "F" + string(1:12)};
        metrics = {'best', 'mean', 'std', 'worst'};
        totalCecValues = 0;

        for g = 1:size(cecGroups, 1)
            prefix = cecGroups{g, 1};
            expFuncs = cecGroups{g, 2}(:);
            mats = struct();
            for m = 1:numel(metrics)
                fn = [prefix '_' metrics{m} '.csv'];
                tbl = readtable(fullfile(cecDir, fn), 'TextType', 'string');
                check(isequal(tbl.Properties.VariableNames, expectedCecCols), ...
                    sprintf('CEC %s: exact column order', fn));
                check(isequal(string(tbl.Func), expFuncs), ...
                    sprintf('CEC %s: exact Func IDs (%d rows)', fn, numel(expFuncs)));
                M = zeros(height(tbl), numel(expectedAlgs));
                for j = 1:numel(expectedAlgs)
                    M(:, j) = double(tbl.(expectedAlgs{j}));
                end
                check(all(isfinite(M(:))), sprintf('CEC %s: all finite', fn));
                mats.(metrics{m}) = M;
                totalCecValues = totalCecValues + numel(M);
            end
            tol = 1e-10 * max(1, abs(mats.mean));
            check(all(mats.std(:) >= 0), sprintf('CEC %s: std >= 0', prefix));
            check(all(mats.best(:) <= mats.mean(:) + tol(:)) && ...
                  all(mats.mean(:) <= mats.worst(:) + tol(:)), ...
                sprintf('CEC %s: best <= mean <= worst', prefix));
        end
        check(totalCecValues == 3600, sprintf('CEC total numeric values == 3600 (actual=%d)', totalCecValues));

        % -----------------------------------------------------------------
        % 2. Verify 3 engineering summary CSVs (full precision + 220/220
        %    published paper values + Spring DE correction & negative check)
        % -----------------------------------------------------------------
        engDir = fullfile(rootDir, 'results', 'summary', 'engineering');
        engSpecs = getPublishedEngineeringSpecs();
        totalEngMatched = 0;

        for pIdx = 1:numel(engSpecs)
            sp = engSpecs(pIdx);
            tbl = readtable(fullfile(engDir, sp.file), 'TextType', 'string');
            [okValid, reason] = validateEngineeringTable(tbl, sp.rows, expectedAlgs);
            check(okValid, sprintf('Engineering %s full-precision invariants (%s)', sp.file, reason));

            % Compare every entry to published 3-decimal paper table
            mat = table2array(tbl(:, expectedAlgs));
            nCells = numel(mat);
            nMatch = 0;
            for r = 1:size(mat, 1)
                for c = 1:size(mat, 2)
                    got3 = sprintf('%.3f', round(mat(r, c), 3));
                    exp3 = sprintf('%.3f', sp.paper3(r, c));
                    if strcmp(got3, exp3)
                        nMatch = nMatch + 1;
                    else
                        logMsg('  [MISMATCH] %s (%s, %s): got=%s (raw=%.17g), paper=%s', ...
                            sp.file, sp.rows(r), expectedAlgs{c}, got3, mat(r, c), exp3);
                    end
                end
            end
            totalEngMatched = totalEngMatched + nMatch;
            check(nMatch == nCells, sprintf('Engineering %s paper 3-decimal match: %d/%d', sp.file, nMatch, nCells));
        end
        check(totalEngMatched == 220, sprintf('Engineering total paper match == 220/220 (actual=%d)', totalEngMatched));

        % Negative test: archived erroneous Spring DE mean (0.012765288 > worst) must be rejected
        springTbl = readtable(fullfile(engDir, 'tension_compression_spring_summary.csv'), 'TextType', 'string');
        badSpring = springTbl;
        meanRowIdx = find(string(badSpring.Metric) == "Mean", 1);
        badSpring.DE(meanRowIdx) = 0.012765288;
        [badOk, badReason] = validateEngineeringTable(badSpring, engSpecs(1).rows, expectedAlgs);
        check(~badOk, sprintf('Negative test rejects erroneous Spring DE mean 0.012765288 (%s)', badReason));

        % Verify unrounded Spring ascending mean ranking: top 3 = DE, GWO, ALDPGA
        springMeans = table2array(springTbl(meanRowIdx, expectedAlgs));
        [~, ord] = sort(springMeans, 'ascend');
        top3 = expectedAlgs(ord(1:3));
        check(isequal(top3, {'DE', 'GWO', 'ALDPGA'}), ...
            sprintf('Spring unrounded ascending mean top-3 == DE, GWO, ALDPGA (got: %s)', strjoin(top3, ', ')));

        rankTbl = readtable(fullfile(engDir, 'engineering_mean_ranks.csv'), 'TextType', 'string');
        springRanks = rankTbl(string(rankTbl.Problem) == "tension_compression_spring", :);
        springRanks = sortrows(springRanks, 'Rank', 'ascend');
        check(isequal(cellstr(springRanks.Algorithm(1:3))', {'DE', 'GWO', 'ALDPGA'}), ...
            'engineering_mean_ranks.csv matches Spring top-3 (DE, GWO, ALDPGA)');

        % -----------------------------------------------------------------
        % 3. Pure-CSV Wilcoxon / Friedman / Post-hoc verification
        % -----------------------------------------------------------------
        wfOutDir = fullfile(outDir, 'test_wilcoxon_friedman');
        wf = run_wilcoxon_friedman(fullfile(cecDir, 'cec2017_100d_mean.csv'), wfOutDir);

        expRplus = [435; 435; 435; 426; 410; 423; 354; 429; 360];
        expRminus = [0; 0; 0; 9; 25; 12; 81; 6; 75];
        check(wf.numFunctions == 29, 'Wilcoxon/Friedman sample size == 29 (CEC2017 100D)');
        check(isequal(wf.wilcoxon.R_plus, expRplus) && isequal(wf.wilcoxon.R_minus, expRminus), ...
            'Wilcoxon R+ and R- match published Table exactly');
        check(all(wf.wilcoxon.sig_raw) && all(wf.wilcoxon.sig_holm) && all(wf.wilcoxon.sig_fdr), ...
            'Wilcoxon sig_raw / sig_holm / sig_fdr all true');
        check(abs(wf.friedmanP - 3.016e-25) / 3.016e-25 < 1e-3, ...
            sprintf('Friedman p-value matches paper 3.016e-25 (got %.4e)', wf.friedmanP));

        expRankAlgs = ["ALDPGA"; "PGA"; "SAO"; "DE"; "RIME"; "GA"; "GWO"; "PSO"; "VO"; "TOC"];
        expRankVals = [1.5862; 3.5517; 3.8276; 4.5862; 4.9655; 6.3793; 7.0000; 7.0000; 7.0000; 9.1034];
        check(isequal(wf.meanRanks.Algorithm, expRankAlgs) && ...
              max(abs(wf.meanRanks.MeanRank - expRankVals)) < 1e-4, ...
            'Friedman MeanRank order and values match published Table');

        % Verify tracked reference CSVs in results/summary/statistics/ match live run
        statDir = fullfile(rootDir, 'results', 'summary', 'statistics');
        refW = readtable(fullfile(statDir, 'wilcoxon_cec2017_100d.csv'), 'TextType', 'string');
        refR = readtable(fullfile(statDir, 'friedman_mean_ranks_cec2017_100d.csv'), 'TextType', 'string');
        refP = readtable(fullfile(statDir, 'friedman_posthoc_aldpga_cec2017_100d.csv'), 'TextType', 'string');
        check(max(abs(refW.p_raw - wf.wilcoxon.p_raw)) < 1e-12 && ...
              max(abs(refW.p_holm - wf.wilcoxon.p_holm)) < 1e-12 && ...
              max(abs(refW.p_fdr - wf.wilcoxon.p_fdr)) < 1e-12, ...
            'Tracked wilcoxon_cec2017_100d.csv matches live CSV recomputation');
        check(max(abs(refR.MeanRank - wf.meanRanks.MeanRank)) < 1e-12, ...
            'Tracked friedman_mean_ranks_cec2017_100d.csv matches live CSV recomputation');
        check(max(abs(refP.p_adj - wf.posthocAldpga.p_adj)) < 1e-12 && ...
              max(abs(refP.Diff - wf.posthocAldpga.Diff)) < 1e-12, ...
            'Tracked friedman_posthoc_aldpga_cec2017_100d.csv matches live CSV recomputation');

        % -----------------------------------------------------------------
        % 4. Pure-CSV order-of-magnitude + edge-case tests
        % -----------------------------------------------------------------
        oomOutDir = fullfile(outDir, 'test_order_of_magnitude');
        oom = run_order_of_magnitude('cec2017_100d', [], oomOutDir);
        refOom = readtable(fullfile(statDir, 'order_of_magnitude_cec2017_100d.csv'), 'TextType', 'string');
        check(height(oom.summary) == 9 && isequal(oom.summary.Mean_Summary, refOom.Mean_Summary) && ...
              isequal(oom.summary.Best_Summary, refOom.Best_Summary) && ...
              isequal(oom.summary.Std_Summary, refOom.Std_Summary), ...
            'Order-of-magnitude CSV run matches tracked summary for all 9 baselines');

        % Edge-case unit test: 10x thresholds, exact ties, and zero values
        synTbl = table(["F1"; "F2"; "F3"; "F4"; "F5"; "F6"], ...
            [100; 10; 10; 10; 5; 0], ...
            [10; 100; 5; 10; 0; 0], ...
            'VariableNames', {'Func', 'BASE', 'ALDPGA'});
        synInput = struct('name', 'synthetic', 'bestTable', synTbl, 'meanTable', synTbl, 'stdTable', synTbl);
        synRes = run_order_of_magnitude(synInput, {'BASE'}, '');
        synSyms = synRes.details.BASE.ALDPGA_best_sym(1:6);
        check(isequal(synSyms, ["++"; "--"; "+"; "+"; "++"; "+"]), ...
            sprintf('Order-of-magnitude edge cases (10x/tie/zero): got [%s]', strjoin(synSyms, ',')));
        check(synRes.summary.ExactTies == 6 && synRes.summary.NonPositiveFallbacks == 6, ...
            'Order-of-magnitude edge-case counters record exact ties and zero fallbacks');

        % -----------------------------------------------------------------
        % 5. Analysis helpers smoke tests (LaTeX export + offscreen plots)
        % -----------------------------------------------------------------
        texOut = fullfile(outDir, 'test_cec2022_20d_table.tex');
        [texLines, wins] = export_latex_table( ...
            fullfile(cecDir, 'cec2022_20d_mean.csv'), ...
            fullfile(cecDir, 'cec2022_20d_std.csv'), texOut);
        check(isfile(texOut) && numel(texLines) == 25 && numel(wins) == 10 && ...
              any(contains(texLines, '\cellcolor{lightblue}')) && ~any(contains(texLines, 'lightbule')), ...
            'export_latex_table writes clean UTF-8 LaTeX rows with fixed lightblue macro');

        rng(42, 'twister');
        figBox = plot_boxplot('CEC2022', 20, 1, rand(30, 10), expectedAlgs, 'Visible', 'off');
        cleanupBox = onCleanup(@() close(figBox)); %#ok<NASGU>
        axBox = findobj(figBox, 'Type', 'axes');
        check(contains(axBox.Title.String, 'CEC2022') && ~contains(axBox.Title.String, 'CEC2017') && ...
              strcmp(axBox.TickLabelInterpreter, 'tex'), ...
            'plot_boxplot displays exact CEC2022 title and tex interpreter');

        curves = repmat(linspace(10, 1, 20), 10, 1) .* (1:10)';
        figEng = plot_engineering_results('Tension/Compression Spring', curves, expectedAlgs, 'Visible', 'off');
        cleanupEng = onCleanup(@() close(figEng)); %#ok<NASGU>
        linesEng = findobj(figEng, 'Type', 'line');
        voLine = findobj(linesEng, 'DisplayName', 'VO');
        aldpgaLine = findobj(linesEng, 'DisplayName', 'ALDPGA');
        check(numel(linesEng) == 10 && ~isequal(voLine.Color, aldpgaLine.Color), ...
            'plot_engineering_results draws 10 lines with distinct VO and ALDPGA colors');

    catch ME
        passed = false;
        failures{end+1} = sprintf('Unhandled exception: %s (%s)', ME.message, ME.identifier); %#ok<AGROW>
        logMsg('[ERROR] %s (%s)', ME.message, ME.identifier);
        logMsg('%s', getReport(ME, 'extended', 'hyperlinks', 'off'));
    end

    if passed
        logMsg('=== OVERALL RESULT: PASS ===');
    else
        logMsg('=== OVERALL RESULT: FAIL (%d failures) ===', numel(failures));
    end
    logMsg('Log saved to: %s', logFile);

    clear cleanupLog;

    if nargout > 0
        report = struct('passed', passed, 'failures', {failures}, 'logFile', logFile, 'lines', {lines});
    elseif ~passed
        error('ALDPGA:Stage2StatsVerificationFailed', ...
            'Stage 2 stats verification failed with %d error(s). See %s', numel(failures), logFile);
    end
end

function [ok, reason] = validateEngineeringTable(tbl, expectedRows, expectedAlgs)
    ok = false;
    if ~isequal(tbl.Properties.VariableNames, [{'Metric'}, expectedAlgs])
        reason = 'column mismatch';
        return;
    end
    if ~isequal(string(tbl.Metric), expectedRows(:))
        reason = 'row mismatch';
        return;
    end
    M = table2array(tbl(:, expectedAlgs));
    if any(~isfinite(M(:)))
        reason = 'non-finite value';
        return;
    end
    bestRow = M(1, :);
    meanRow = M(2, :);
    stdRow  = M(3, :);
    worstRow = M(4, :);
    if any(stdRow < 0)
        reason = 'negative std';
        return;
    end
    tol = 1e-12 * max(1, abs(meanRow));
    if any(bestRow > meanRow + tol)
        reason = 'best > mean';
        return;
    end
    if any(meanRow > worstRow + tol)
        reason = 'mean > worst';
        return;
    end
    ok = true;
    reason = 'ok';
end

function specs = getPublishedEngineeringSpecs()
    % Exact 3-decimal tables from Symmetry 2026, 18(1), 64 (symmetry-4029563.tex)
    specs(1).file = 'tension_compression_spring_summary.csv';
    specs(1).rows = ["Best"; "Mean"; "Std"; "Worst"; "X1"; "X2"; "X3"];
    specs(1).paper3 = [ ...
        0.013, 0.013, 0.013, 0.013, 0.013, 0.013, 0.013, 0.013, 0.013, 0.013; ...
        0.013, 0.013, 0.013, 0.015, 0.013, 0.017, 0.014, 0.015, 0.013, 0.013; ...
        0.000, 0.003, 0.000, 0.002, 0.000, 0.002, 0.001, 0.002, 0.000, 0.000; ...
        0.013, 0.030, 0.014, 0.021, 0.013, 0.018, 0.018, 0.018, 0.014, 0.013; ...
        0.051, 0.052, 0.053, 0.062, 0.052, 0.067, 0.057, 0.062, 0.052, 0.052; ...
        0.334, 0.375, 0.394, 0.632, 0.357, 0.851, 0.520, 0.680, 0.363, 0.370; ...
        12.857, 11.995, 9.838, 4.904, 11.281, 3.019, 7.318, 4.154, 11.615, 10.933];

    specs(2).file = 'three_bar_truss_summary.csv';
    specs(2).rows = ["Best"; "Mean"; "Std"; "Worst"; "X1"; "X2"];
    specs(2).paper3 = [ ...
        263.896, 263.896, 263.896, 263.897, 263.896, 263.901, 263.896, 263.896, 263.896, 263.896; ...
        263.897, 263.896, 263.896, 266.287, 263.896, 265.257, 263.955, 263.909, 263.900, 263.898; ...
        0.001,   0.000,   0.000,   2.973,   0.000,   2.116,   0.156,   0.010,   0.008,   0.004; ...
        263.899, 263.897, 263.896, 273.974, 263.896, 272.508, 264.732, 263.936, 263.938, 263.915; ...
        0.789,   0.789,   0.789,   0.798,   0.789,   0.801,   0.789,   0.788,   0.788,   0.790; ...
        0.408,   0.408,   0.408,   0.406,   0.408,   0.388,   0.407,   0.410,   0.409,   0.406];

    specs(3).file = 'cantilever_beam_summary.csv';
    specs(3).rows = ["Best"; "Mean"; "Std"; "Worst"; "X1"; "X2"; "X3"; "X4"; "X5"];
    specs(3).paper3 = [ ...
        1.340, 1.340, 1.340, 1.356, 1.340, 1.342, 1.340, 1.340, 1.340, 1.340; ...
        1.340, 1.340, 1.340, 1.615, 1.340, 1.434, 1.340, 1.340, 1.340, 1.340; ...
        0.000, 0.000, 0.000, 0.209, 0.000, 0.099, 0.000, 0.000, 0.000, 0.000; ...
        1.340, 1.340, 1.340, 2.056, 1.340, 1.667, 1.340, 1.340, 1.340, 1.340; ...
        6.018, 6.018, 6.016, 7.345, 6.015, 6.083, 6.016, 6.016, 6.013, 6.015; ...
        5.310, 5.314, 5.309, 6.699, 5.310, 5.665, 5.309, 5.308, 5.305, 5.307; ...
        4.495, 4.492, 4.495, 5.115, 4.494, 5.028, 4.494, 4.494, 4.501, 4.496; ...
        3.499, 3.501, 3.502, 4.115, 3.502, 3.827, 3.502, 3.500, 3.501, 3.502; ...
        2.152, 2.150, 2.153, 2.607, 2.152, 2.383, 2.153, 2.156, 2.154, 2.154];
end
