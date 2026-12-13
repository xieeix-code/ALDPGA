function res = run_wilcoxon_friedman(csvPath, outDir)
% RUN_WILCOXON_FRIEDMAN  Run Wilcoxon signed-rank (with Holm and FDR
%   corrections), Friedman global test, and Bonferroni post-hoc analysis
%   directly from a benchmark mean-fitness summary CSV.
%
%   res = RUN_WILCOXON_FRIEDMAN() uses results/summary/cec/cec2017_100d_mean.csv
%   and writes CSV outputs to outputs/statistics/wilcoxon_friedman/.
%
%   res = RUN_WILCOXON_FRIEDMAN(csvPath, outDir) overrides the input CSV
%   and/or output directory (pass '' to skip writing files).
%
%   Dependencies:
%     - Statistics and Machine Learning Toolbox (signrank, tiedrank,
%       friedman, multcompare).

    thisDir = fileparts(mfilename('fullpath'));
    rootDir = fileparts(fileparts(fileparts(thisDir)));

    if nargin < 1 || isempty(csvPath)
        csvPath = fullfile(rootDir, 'results', 'summary', 'cec', 'cec2017_100d_mean.csv');
    end
    if nargin < 2
        outDir = fullfile(rootDir, 'outputs', 'statistics', 'wilcoxon_friedman');
    end

    if ~isfile(csvPath)
        error('ALDPGA:MissingInputCSV', 'Input CSV not found: %s', csvPath);
    end

    T = readtable(csvPath, 'TextType', 'string');
    baselines = {'GWO', 'TOC', 'PSO', 'GA', 'DE', 'RIME', 'SAO', 'VO', 'PGA'};
    target = 'ALDPGA';
    allAlgs = [baselines, {target}];

    missingCols = setdiff(allAlgs, T.Properties.VariableNames);
    if ~isempty(missingCols)
        error('ALDPGA:MissingColumns', 'Missing required columns: %s', strjoin(missingCols, ', '));
    end

    m = numel(baselines);
    xAll = double(T.(target));
    if any(~isfinite(xAll))
        error('ALDPGA:NonFiniteValues', 'Target column %s contains non-finite values.', target);
    end

    R_plus = zeros(m, 1);
    R_minus = zeros(m, 1);
    p_raw = zeros(m, 1);

    % 1. Pairwise two-sided Wilcoxon signed-rank tests (ALDPGA vs each baseline)
    for k = 1:m
        yAll = double(T.(baselines{k}));
        if any(~isfinite(yAll))
            error('ALDPGA:NonFiniteValues', 'Column %s contains non-finite values.', baselines{k});
        end
        d = yAll - xAll;
        dNz = d(d ~= 0);

        p_raw(k) = signrank(yAll, xAll, 'tail', 'both');

        r = tiedrank(abs(dNz));
        R_plus(k) = sum(r(dNz > 0));
        R_minus(k) = sum(r(dNz < 0));
    end

    % 2. Multiple-comparison p-value adjustments (Holm-Bonferroni and BH FDR)
    alpha = 0.05;
    p_holm = holmAdjust(p_raw);
    p_fdr = fdrBhAdjust(p_raw);
    sig_raw = p_raw < alpha;
    sig_holm = p_holm < alpha;
    sig_fdr = p_fdr < alpha;

    Comparison = strcat(string(target), " vs ", string(baselines(:)));
    wilcoxonTable = table(Comparison, R_plus, R_minus, p_raw, p_holm, p_fdr, ...
        sig_raw, sig_holm, sig_fdr, ...
        'VariableNames', {'Comparison', 'R_plus', 'R_minus', 'p_raw', 'p_holm', ...
        'p_fdr', 'sig_raw', 'sig_holm', 'sig_fdr'});

    % 3. Friedman global test across all K algorithms (blocks = benchmark functions)
    K = numel(allAlgs);
    M = zeros(height(T), K);
    for j = 1:K
        M(:, j) = double(T.(allAlgs{j}));
    end

    [friedmanP, friedmanAnova, statsF] = friedman(M, 1, 'off');
    meanRanks = statsF.meanranks(:);
    rankTable = table(string(allAlgs(:)), meanRanks, 'VariableNames', {'Algorithm', 'MeanRank'});
    rankTable = sortrows(rankTable, 'MeanRank', 'ascend');

    % 4. Bonferroni post-hoc multiple comparison anchored on ALDPGA
    c = multcompare(statsF, 'CType', 'bonferroni', 'Display', 'off');
    posthocAll = array2table(c, 'VariableNames', {'i', 'j', 'LowerCI', 'Diff', 'UpperCI', 'p_adj'});
    posthocAll.Alg_i = string(allAlgs(posthocAll.i))';
    posthocAll.Alg_j = string(allAlgs(posthocAll.j))';
    posthocAll = movevars(posthocAll, {'Alg_i', 'Alg_j'}, 'Before', 'i');

    idx = (posthocAll.Alg_i == string(target)) | (posthocAll.Alg_j == string(target));
    posthocAldpga = posthocAll(idx, {'Alg_i', 'Alg_j', 'i', 'j', 'LowerCI', 'Diff', 'UpperCI', 'p_adj'});

    for rIdx = 1:height(posthocAldpga)
        if posthocAldpga.Alg_j(rIdx) == string(target)
            tmpName = posthocAldpga.Alg_i(rIdx);
            posthocAldpga.Alg_i(rIdx) = posthocAldpga.Alg_j(rIdx);
            posthocAldpga.Alg_j(rIdx) = tmpName;

            tmpIdx = posthocAldpga.i(rIdx);
            posthocAldpga.i(rIdx) = posthocAldpga.j(rIdx);
            posthocAldpga.j(rIdx) = tmpIdx;

            oldL = posthocAldpga.LowerCI(rIdx);
            oldU = posthocAldpga.UpperCI(rIdx);
            posthocAldpga.Diff(rIdx) = -posthocAldpga.Diff(rIdx);
            posthocAldpga.LowerCI(rIdx) = -oldU;
            posthocAldpga.UpperCI(rIdx) = -oldL;
        end
    end
    posthocAldpga = sortrows(posthocAldpga, 'p_adj', 'ascend');

    if ~isempty(outDir)
        if ~isfolder(outDir)
            mkdir(outDir);
        end
        writetable(wilcoxonTable, fullfile(outDir, 'wilcoxon_results.csv'));
        writetable(rankTable, fullfile(outDir, 'friedman_mean_ranks.csv'));
        writetable(posthocAll, fullfile(outDir, 'friedman_multcompare_all.csv'));
        writetable(posthocAldpga, fullfile(outDir, 'friedman_posthoc_aldpga.csv'));
    end

    res = struct( ...
        'csvPath', csvPath, ...
        'numFunctions', height(T), ...
        'alpha', alpha, ...
        'wilcoxon', wilcoxonTable, ...
        'friedmanP', friedmanP, ...
        'friedmanAnova', {friedmanAnova}, ...
        'meanRanks', rankTable, ...
        'posthocAll', posthocAll, ...
        'posthocAldpga', posthocAldpga, ...
        'outDir', outDir);
end

function pAdj = holmAdjust(p)
% HOLMADJUST  Holm-Bonferroni step-down adjusted p-values (FWER control).
    p = p(:);
    m = numel(p);
    [ps, idx] = sort(p, 'ascend');
    adjSorted = min(1, cummax((m - (1:m)' + 1) .* ps));
    pAdj = zeros(m, 1);
    pAdj(idx) = adjSorted;
end

function pAdj = fdrBhAdjust(p)
% FDRBHADJUST  Benjamini-Hochberg step-up adjusted p-values (FDR control).
    p = p(:);
    m = numel(p);
    [ps, idx] = sort(p, 'ascend');
    adjSorted = min(1, flipud(cummin(flipud(ps .* m ./ (1:m)'))));
    pAdj = zeros(m, 1);
    pAdj(idx) = adjSorted;
end
