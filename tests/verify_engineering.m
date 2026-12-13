function report = verify_engineering()
% VERIFY_ENGINEERING  Verification suite for Stage 2 Commit 2 (engineering
%   benchmarks, per-problem constraint evaluators, dual penalty configs,
%   three-bar floating-point boundary sensitivity, and standalone runner).
%
%   Logs are written to outputs/verify_engineering_log.txt (ignored by Git).

    thisDir = fileparts(mfilename('fullpath'));
    rootDir = fileparts(thisDir);
    outDir = fullfile(rootDir, 'outputs');
    if ~isfolder(outDir)
        mkdir(outDir);
    end
    logFile = fullfile(outDir, 'verify_engineering_log.txt');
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
        addpath(fullfile(rootDir, 'algorithms'), '-begin');
        addpath(fullfile(rootDir, 'benchmarks', 'engineering'), '-begin');
        addpath(fullfile(rootDir, 'experiments', 'engineering'), '-begin');

        logMsg('=== ALDPGA Stage 2 Commit 2 Verification (Engineering Benchmarks) ===');
        logMsg('Timestamp      : %s', char(datetime('now', 'Format', 'yyyy-MM-dd HH:mm:ss')));
        logMsg('MATLAB version : %s (%s)', version, computer);

        % -----------------------------------------------------------------
        % 1. Validate all 8 problems: dimensions, bounds, paper/extended tags,
        %    finite evaluation, and dimension-guard error handling
        % -----------------------------------------------------------------
        expectedDims = [3, 4, 2, 4, 7, 4, 10, 5];
        expectedPaper = [true, false, true, false, false, false, false, true];
        expectedCon = [4, 4, 3, 7, 11, 0, 9, 1];

        for id = 1:8
            [lb, ub, dim, fobj, info] = engineering_problems(id);
            xMid = 0.5 * (lb + ub);
            yMid = fobj(xMid);
            [isFeas, viol, g, det] = evaluate_engineering_constraints(id, xMid);

            check(dim == expectedDims(id) && numel(lb) == dim && numel(ub) == dim && all(lb < ub), ...
                sprintf('Problem %d (%s): dim=%d and lb < ub', id, info.key, dim));
            check(info.isPaperProblem == expectedPaper(id) && info.numConstraints == expectedCon(id), ...
                sprintf('Problem %d (%s): paperFlag=%d, numConstraints=%d', ...
                id, info.key, info.isPaperProblem, info.numConstraints));
            check(isfinite(yMid) && abs(yMid - det.fitness) == 0 && numel(g) == expectedCon(id) && ...
                  islogical(isFeas) && isfinite(viol) && viol >= 0, ...
                sprintf('Problem %d (%s): finite objective & consistent constraint evaluator', id, info.key));

            % Verify wrong-dimension input is explicitly rejected (no silent 4D indexing)
            wrongErr = false;
            try
                evaluate_engineering_constraints(id, ones(1, dim + 1));
            catch
                wrongErr = true;
            end
            check(wrongErr, sprintf('Problem %d (%s): rejects mismatched vector length', id, info.key));
        end

        % -----------------------------------------------------------------
        % 2. Spring dual penalty configurations (1e6 paper vs 1e3 legacy)
        % -----------------------------------------------------------------
        [~, ~, ~, fSp6, infoSp6] = engineering_problems(1, 'paper_1e6');
        [~, ~, ~, fSp3, infoSp3] = engineering_problems(1, 'legacy_1e3');
        xSpFeas = [0.06, 0.50, 10.0]; % strictly interior: all g < -0.13
        xSpInf  = [0.05, 0.25, 2.0]; % violates g1 > 0

        [isF1, v1, ~, d1] = evaluate_engineering_constraints(1, xSpFeas, 'paper_1e6');
        [isF2, v2, ~, d2] = evaluate_engineering_constraints(1, xSpInf, 'paper_1e6');
        [~, ~, ~, d3] = evaluate_engineering_constraints(1, xSpInf, 'legacy_1e3');
        check(isF1 && v1 == 0 && d1.penalty == 0 && fSp6(xSpFeas) == fSp3(xSpFeas), ...
            'Spring feasible point: zero penalty and identical fitness under 1e6 and 1e3');
        check(~isF2 && v2 > 0 && d2.penalty > 0 && abs(d2.penalty / d3.penalty - 1e3) < 1e-12 && ...
              infoSp6.penaltyFactor == 1e6 && infoSp3.penaltyFactor == 1e3, ...
            'Spring infeasible point: exact 1e3 penalty ratio between paper_1e6 and legacy_1e3');

        % -----------------------------------------------------------------
        % 3. Three-bar truss: dual penalty configs (1e101 vs 1e6) and
        %    interior / boundary / exterior + floating-point expression order
        % -----------------------------------------------------------------
        [~, ~, ~, fTb101, infoTb101] = engineering_problems(3, 'archive_1e101');
        [~, ~, ~, fTb6, infoTb6] = engineering_problems(3, 'unified_1e6');
        check(infoTb101.penaltyFactor == 10e100 && infoTb6.penaltyFactor == 1e6, ...
            'Three-bar truss supports both archive_1e101 (1e101) and unified_1e6 (1e6)');

        % 3a. Strictly interior point (g < 0)
        xTbIn = [0.85, 0.50];
        [inF101, inV101, gIn, dIn101] = evaluate_engineering_constraints(3, xTbIn, 'archive_1e101');
        [~, ~, ~, dIn6] = evaluate_engineering_constraints(3, xTbIn, 'unified_1e6');
        check(inF101 && all(gIn < 0) && inV101 == 0 && dIn101.penalty == 0 && ...
              fTb101(xTbIn) == dIn101.rawObjective && fTb101(xTbIn) == fTb6(xTbIn) && dIn6.penalty == 0, ...
            sprintf('Three-bar interior point: feasible (max g=%.3e), identical under 1e101 & 1e6', max(gIn)));

        % 3b. Strictly exterior point (g > 0)
        xTbOut = [0.20, 0.20];
        [outF101, outV101, gOut, dOut101] = evaluate_engineering_constraints(3, xTbOut, 'archive_1e101');
        [~, ~, ~, dOut6] = evaluate_engineering_constraints(3, xTbOut, 'unified_1e6');
        check(~outF101 && any(gOut > 0) && outV101 > 0 && dOut101.penalty > 0 && dOut6.penalty > 0 && ...
              abs((dOut101.penalty / dOut6.penalty) - 1e95) / 1e95 < 1e-12, ...
            sprintf('Three-bar exterior point: infeasible (viol=%.4f), exact 1e95 penalty ratio', outV101));

        % 3c. Analytical boundary point (g1 == 0 under sqrt(2)*x1^2, while
        %     rewriting as sqrt(2)*x1*x1 yields +4.441e-16 -> ~1.972e+70 at 1e101)
        x1b = 0.7812;
        x2b = sqrt(2) * x1b * (1 - x1b) / (2 * x1b - 1);
        xTbBnd = [x1b, x2b];
        [bndFeas, bndViol, gBnd, dBnd101] = evaluate_engineering_constraints(3, xTbBnd, 'archive_1e101');
        [~, ~, ~, dBnd6] = evaluate_engineering_constraints(3, xTbBnd, 'unified_1e6');
        % Compare archived expression sqrt(2)*x1^2 vs rewritten sqrt(2)*x1*x1
        g1Pow = 2*(sqrt(2)*x1b + x2b)/(sqrt(2)*x1b^2 + 2*x1b*x2b) - 2;
        g1Mul = 2*(sqrt(2)*x1b + x2b)/(sqrt(2)*x1b*x1b + 2*x1b*x2b) - 2;
        logMsg('[INFO] Three-bar boundary probe: g1(x1^2)=%.3e, g1(x1*x1)=%.3e, diff=%.3e, bndFeas=%d, bndViol=%.3e, pen101=%.3e, pen6=%.3e', ...
            g1Pow, g1Mul, g1Mul - g1Pow, bndFeas, bndViol, dBnd101.penalty, dBnd6.penalty);
        check(bndFeas && bndViol == 0 && dBnd101.penalty == 0 && dBnd6.penalty == 0 && ...
              abs(gBnd(1)) < 1e-14 && gBnd(1) == g1Pow && gBnd(2) < 0 && gBnd(3) < 0, ...
            'Three-bar boundary point: exact sqrt(2)*x1^2 preserved (feasible, zero penalty under 1e101 & 1e6)');

        % Verify perturbation just outside boundary (+1e-15 on g1) scales quadratically with 1e101
        xTbEpsOut = [x1b - 1e-12, x2b];
        [epsF, epsV, gEps, dEps101] = evaluate_engineering_constraints(3, xTbEpsOut, 'archive_1e101');
        [~, ~, ~, dEps6] = evaluate_engineering_constraints(3, xTbEpsOut, 'unified_1e6');
        check(~epsF && epsV > 0 && gEps(1) > 0 && dEps101.penalty > 1e70 && dEps6.penalty < 1e-10, ...
            sprintf('Three-bar near-boundary exterior (+1e-12): pen101=%.3e vs pen6=%.3e', ...
            dEps101.penalty, dEps6.penalty));

        % -----------------------------------------------------------------
        % 4. Cantilever beam feasible/infeasible check
        % -----------------------------------------------------------------
        xCbFeas = [6.02, 5.31, 4.50, 3.51, 2.16];
        xCbInf  = [1.0, 1.0, 1.0, 1.0, 1.0];
        [cbF1, cbV1, ~, cbD1] = evaluate_engineering_constraints(8, xCbFeas);
        [cbF2, cbV2, ~, cbD2] = evaluate_engineering_constraints(8, xCbInf);
        check(cbF1 && cbV1 == 0 && cbD1.penalty == 0 && ~cbF2 && cbV2 > 0 && cbD2.penalty > 0, ...
            'Cantilever beam feasible and infeasible constraint checks');

        % -----------------------------------------------------------------
        % 5. Standalone run_engineering smoke test (default paper problems [1,3,8])
        % -----------------------------------------------------------------
        runOutDir = fullfile(outDir, 'test_engineering_run');
        res = run_engineering('NumRuns', 2, 'PopSize', 10, 'MaxIter', 10, ...
            'UseParallel', false, 'OutDir', runOutDir);

        probKeys = fieldnames(res.problems);
        check(isequal(probKeys, {'tension_compression_spring'; 'three_bar_truss'; 'cantilever_beam'}), ...
            'run_engineering defaults strictly to paper problems [1, 3, 8]');

        for k = 1:numel(probKeys)
            pr = res.problems.(probKeys{k});
            st = pr.algorithms.ALDPGA;
            lb = pr.info.lb;
            ub = pr.info.ub;
            inBounds = all(all(st.solutions >= lb)) && all(all(st.solutions <= ub));
            check(inBounds && isfinite(st.bestFitness) && st.iterations == 10 && ...
                  all(st.functionEvaluations > 0) && isfile(pr.csvPath), ...
                sprintf('run_engineering %s: bounds, finite fitness, FEs=%g, CSV saved', ...
                probKeys{k}, st.meanFunctionEvaluations));
            % Re-verify constraint evaluation matches recorded feasibleRatePct & violationMean
            reFeas = false(2, 1); reViol = zeros(2, 1);
            for r = 1:2
                [reFeas(r), reViol(r)] = evaluate_engineering_constraints( ...
                    pr.info.id, st.solutions(r, :), pr.info.penaltyConfig);
            end
            check(abs(st.feasibleRatePct - mean(double(reFeas))*100) == 0 && ...
                  abs(st.violationMean - mean(reViol)) <= 1e-12, ...
                sprintf('run_engineering %s: feasibleRate=%.1f%%, violMean=%.3e verified', ...
                probKeys{k}, st.feasibleRatePct, st.violationMean));
        end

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
        error('ALDPGA:EngineeringVerificationFailed', ...
            'Engineering verification failed with %d error(s). See %s', numel(failures), logFile);
    end
end
