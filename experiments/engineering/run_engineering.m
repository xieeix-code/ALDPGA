function results = run_engineering(varargin)
% RUN_ENGINEERING  Run ALDPGA (and optional available baselines) on the
%   engineering design optimization benchmarks.
%
%   results = RUN_ENGINEERING(...) runs the three paper problems [1, 3, 8]
%   by default in standalone mode (ALDPGA only). Extended problems
%   [2, 4, 5, 6, 7] must be requested explicitly via 'Problems'.
%
%   Name-Value Options:
%     'Problems'        - Vector of problem IDs (default: [1, 3, 8]).
%     'Algorithms'      - Cell/string array of algorithm names (default: {'ALDPGA'}).
%     'NumRuns'         - Independent runs per problem (default: 30).
%     'PopSize'         - Population size N (default: 30).
%     'MaxIter'         - Maximum iterations T (default: 3000).
%     'SpringPenalty'   - 'paper_1e6' (default) or 'legacy_1e3'.
%     'ThreeBarPenalty' - 'archive_1e101' (default) or 'unified_1e6'.
%     'UseParallel'     - Logical flag for parfor (default: false; requires
%                         Parallel Computing Toolbox; never deletes an
%                         existing caller-owned pool).
%     'OutDir'          - Output directory (default: outputs/engineering/;
%                         pass '' to skip saving CSV summaries).
%
%   Outputs:
%     results - Struct containing metadata and per-problem/per-algorithm
%               fitness statistics, design-variable means, exact constraint
%               feasibility rates, mean violations, iterations, and
%               objective function evaluation counts.

    thisDir = fileparts(mfilename('fullpath'));
    rootDir = fileparts(fileparts(thisDir));

    p = inputParser;
    addParameter(p, 'Problems', [1, 3, 8], @(v) isnumeric(v) && ~isempty(v));
    addParameter(p, 'Algorithms', {'ALDPGA'}, @(v) iscell(v) || isstring(v) || ischar(v));
    addParameter(p, 'NumRuns', 30, @(v) isscalar(v) && v >= 1 && v == floor(v));
    addParameter(p, 'PopSize', 30, @(v) isscalar(v) && v >= 2 && v == floor(v));
    addParameter(p, 'MaxIter', 3000, @(v) isscalar(v) && v >= 1 && v == floor(v));
    addParameter(p, 'SpringPenalty', 'paper_1e6', @(v) ischar(v) || isstring(v));
    addParameter(p, 'ThreeBarPenalty', 'archive_1e101', @(v) ischar(v) || isstring(v));
    addParameter(p, 'UseParallel', false, @islogical);
    addParameter(p, 'OutDir', fullfile(rootDir, 'outputs', 'engineering'), @(v) ischar(v) || isstring(v));
    parse(p, varargin{:});
    opt = p.Results;

    algs = cellstr(opt.Algorithms);
    addpath(fullfile(rootDir, 'algorithms'), '-begin');
    addpath(fullfile(rootDir, 'benchmarks', 'engineering'), '-begin');

    % Verify every requested algorithm is available on the MATLAB path
    algPaths = struct();
    for a = 1:numel(algs)
        algName = algs{a};
        resolved = which(algName);
        if isempty(resolved)
            error('ALDPGA:MissingAlgorithm', ...
                'Algorithm "%s" was not found on the MATLAB path.', algName);
        end
        algPaths.(algName) = resolved;
    end

    usePar = opt.UseParallel;
    if usePar
        if ~license('test', 'Distrib_Computing_Toolbox')
            error('ALDPGA:MissingParallelToolbox', ...
                'UseParallel=true requires Parallel Computing Toolbox.');
        end
        if isempty(gcp('nocreate'))
            parpool('Processes');
        end
    end

    outDir = char(opt.OutDir);
    if ~isempty(outDir) && ~isfolder(outDir)
        mkdir(outDir);
    end

    problemResults = struct();
    for pIdx = 1:numel(opt.Problems)
        pid = opt.Problems(pIdx);
        penCfg = 'default';
        if pid == 1
            penCfg = char(opt.SpringPenalty);
        elseif pid == 3
            penCfg = char(opt.ThreeBarPenalty);
        end

        [lb, ub, dim, fobj, info] = engineering_problems(pid, penCfg);
        algStats = struct();
        summaryMat = zeros(6 + dim, numel(algs));

        for a = 1:numel(algs)
            algName = algs{a};
            algHandle = str2func(algName);
            nRuns = opt.NumRuns;
            popSize = opt.PopSize;
            maxIter = opt.MaxIter;

            runFit = zeros(nRuns, 1);
            runX = zeros(nRuns, dim);
            runCurves = zeros(nRuns, maxIter);
            runFeas = false(nRuns, 1);
            runViol = zeros(nRuns, 1);
            runFEs = zeros(nRuns, 1);

            if usePar
                parfor m = 1:nRuns
                    [rf, rx, rc, isF, vl, nFe] = runSingleTrial( ...
                        algHandle, pid, penCfg, popSize, maxIter, lb, ub, dim, fobj, m);
                    runFit(m) = rf;
                    runX(m, :) = rx;
                    runCurves(m, :) = rc;
                    runFeas(m) = isF;
                    runViol(m) = vl;
                    runFEs(m) = nFe;
                end
            else
                for m = 1:nRuns
                    [rf, rx, rc, isF, vl, nFe] = runSingleTrial( ...
                        algHandle, pid, penCfg, popSize, maxIter, lb, ub, dim, fobj, m);
                    runFit(m) = rf;
                    runX(m, :) = rx;
                    runCurves(m, :) = rc;
                    runFeas(m) = isF;
                    runViol(m) = vl;
                    runFEs(m) = nFe;
                end
            end

            [bestFit, bestIdx] = min(runFit);
            meanFit = mean(runFit);
            stdFit = std(runFit, 0);
            worstFit = max(runFit);
            meanX = mean(runX, 1);
            feasRate = mean(double(runFeas)) * 100;
            violMean = mean(runViol);

            algStats.(algName) = struct( ...
                'runs', runFit, ...
                'solutions', runX, ...
                'curves', runCurves, ...
                'bestFitness', bestFit, ...
                'bestVector', runX(bestIdx, :), ...
                'bestCurve', runCurves(bestIdx, :), ...
                'meanFitness', meanFit, ...
                'stdFitness', stdFit, ...
                'worstFitness', worstFit, ...
                'meanVector', meanX, ...
                'feasibleRuns', runFeas, ...
                'violations', runViol, ...
                'feasibleRatePct', feasRate, ...
                'violationMean', violMean, ...
                'iterations', maxIter, ...
                'functionEvaluations', runFEs, ...
                'meanFunctionEvaluations', mean(runFEs));

            summaryMat(1, a) = bestFit;
            summaryMat(2, a) = meanFit;
            summaryMat(3, a) = stdFit;
            summaryMat(4, a) = worstFit;
            summaryMat(5, a) = feasRate;
            summaryMat(6, a) = violMean;
            summaryMat(7:end, a) = meanX(:);
        end

        rowLabels = [{'Best', 'Mean', 'Std', 'Worst', 'FeasibleRatePct', 'ViolationMean'}, ...
            arrayfun(@(d) sprintf('X%d', d), 1:dim, 'UniformOutput', false)];
        summaryTable = array2table(summaryMat, 'VariableNames', algs);
        summaryTable.Metric = string(rowLabels(:));
        summaryTable = movevars(summaryTable, 'Metric', 'Before', 1);

        csvPath = '';
        if ~isempty(outDir)
            csvPath = fullfile(outDir, sprintf('%s_%s_run_summary.csv', info.key, info.penaltyConfig));
            writetable(summaryTable, csvPath);
        end

        problemResults.(info.key) = struct( ...
            'info', info, ...
            'algorithms', algStats, ...
            'summaryTable', summaryTable, ...
            'csvPath', csvPath);
    end

    results = struct( ...
        'timestamp', char(datetime('now', 'Format', 'yyyy-MM-dd HH:mm:ss')), ...
        'matlabVersion', version, ...
        'platform', computer, ...
        'problemsRequested', opt.Problems, ...
        'algorithmsRequested', {algs}, ...
        'algorithmPaths', algPaths, ...
        'numRuns', opt.NumRuns, ...
        'popSize', opt.PopSize, ...
        'maxIter', opt.MaxIter, ...
        'useParallel', usePar, ...
        'outDir', outDir, ...
        'problems', problemResults);
end

function [bestFit, bestX, curve, isFeas, viol, feCount] = runSingleTrial( ...
        algHandle, pid, penCfg, popSize, maxIter, lb, ub, dim, fobj, seed)
    rng(seed, 'twister');
    feCount = 0;
    function y = countedObj(x)
        feCount = feCount + 1;
        y = fobj(x);
    end
    [bestFit, bestX, curve] = algHandle(popSize, maxIter, lb, ub, dim, @countedObj);
    [isFeas, viol] = evaluate_engineering_constraints(pid, bestX, penCfg);
end
