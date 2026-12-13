function results = run_cec_suite(suiteYear, varargin)
% RUN_CEC_SUITE  Shared runner for CEC2017, CEC2020, and CEC2022 benchmark
%   experiments in 'standalone' (ALDPGA only) or 'comparison' mode.
%
%   Use the year-specific entrypoints run_cec2017, run_cec2020, or
%   run_cec2022 rather than calling this helper directly.
%
%   Name-Value Options:
%     'Dim'                 - Problem dimensionality (suite-dependent).
%     'Functions'           - Function IDs to evaluate (default: suite set;
%                             CEC2017 excludes F2).
%     'Mode'                - 'standalone' (default, ALDPGA only) or
%                             'comparison' (ALDPGA + requested baselines).
%     'Algorithms'          - Explicit algorithm list (defaults to {'ALDPGA'}
%                             in standalone, all 10 paper algorithms in
%                             comparison mode).
%     'NumRuns'             - Independent runs per function (default: 30).
%     'PopSize'             - Population size N (default: 30).
%     'MaxIter'             - Maximum iterations T (default: 3000).
%     'UseParallel'         - Use parfor (default: false; requires Parallel
%                             Computing Toolbox; never closes caller pool).
%     'InputDir'            - Directory holding local cec*_func MEX and
%                             input_data/ (default: benchmarks/<suiteYear>/).
%     'ExternalBaselineDir' - Directory holding local baseline .m files
%                             (default: algorithms/baselines/external/).
%     'OutDir'              - Output folder (default:
%                             outputs/comparison/<suite>_<dim>d/; pass ''
%                             to skip writing CSVs).

    thisDir = fileparts(mfilename('fullpath'));
    rootDir = fileparts(fileparts(thisDir));

    [validDims, defaultDim, defaultFuncs, mexName, wrapperPrefix] = suiteDefaults(suiteYear);
    yearDir = fullfile(rootDir, 'benchmarks', suiteYear);
    paperAlgs = {'GWO', 'TOC', 'PSO', 'GA', 'DE', 'RIME', 'SAO', 'VO', 'PGA', 'ALDPGA'};

    p = inputParser;
    addParameter(p, 'Dim', defaultDim, @(v) isscalar(v) && ismember(v, validDims));
    addParameter(p, 'Functions', defaultFuncs, @(v) isnumeric(v) && ~isempty(v));
    addParameter(p, 'Mode', 'standalone', @(v) ismember(lower(char(v)), {'standalone', 'comparison'}));
    addParameter(p, 'Algorithms', {}, @(v) iscell(v) || isstring(v) || ischar(v));
    addParameter(p, 'NumRuns', 30, @(v) isscalar(v) && v >= 1 && v == floor(v));
    addParameter(p, 'PopSize', 30, @(v) isscalar(v) && v >= 2 && v == floor(v));
    addParameter(p, 'MaxIter', 3000, @(v) isscalar(v) && v >= 1 && v == floor(v));
    addParameter(p, 'UseParallel', false, @islogical);
    addParameter(p, 'InputDir', yearDir, @(v) ischar(v) || isstring(v));
    addParameter(p, 'ExternalBaselineDir', fullfile(rootDir, 'algorithms', 'baselines', 'external'), ...
        @(v) ischar(v) || isstring(v));
    addParameter(p, 'OutDir', 'DEFAULT', @(v) ischar(v) || isstring(v));
    parse(p, varargin{:});
    opt = p.Results;

    modeStr = lower(char(opt.Mode));
    if isempty(opt.Algorithms)
        if strcmp(modeStr, 'standalone')
            algs = {'ALDPGA'};
        else
            algs = paperAlgs;
        end
    else
        algs = cellstr(opt.Algorithms);
    end

    dataParentDir = char(opt.InputDir);
    extBaseDir = char(opt.ExternalBaselineDir);
    outDir = char(opt.OutDir);
    if strcmp(outDir, 'DEFAULT')
        outDir = fullfile(rootDir, 'outputs', 'comparison', ...
            sprintf('%s_%dd', lower(suiteYear), opt.Dim));
    end

    origPath = path;
    origPwd = pwd;
    cleanupEnv = onCleanup(@() restoreRunEnv(origPath, origPwd, mexName)); %#ok<NASGU>

    addpath(fullfile(rootDir, 'algorithms'), '-begin');
    addpath(fullfile(rootDir, 'algorithms', 'baselines'), '-begin');
    addpath(yearDir, '-begin');
    if ~strcmpi(dataParentDir, yearDir) && isfolder(dataParentDir)
        addpath(dataParentDir, '-begin');
    end

    % 1. Verify requested baselines are explicitly present (never skip silently)
    requestedBaselines = setdiff(algs, {'ALDPGA'}, 'stable');
    regInfo = struct('available', {{}}, 'missing', {{}}, 'resolvedPaths', struct());
    if ~isempty(requestedBaselines)
        regInfo = register_baselines(requestedBaselines, extBaseDir);
        if ~isempty(regInfo.missing)
            error('ALDPGA:MissingBaselines', ...
                'Comparison mode missing baseline(s) in %s: %s. See algorithms/baselines/README.md.', ...
                extBaseDir, strjoin(regInfo.missing, ', '));
        end
    end
    addpath(fullfile(rootDir, 'algorithms'), '-begin');

    algPaths = struct();
    for a = 1:numel(algs)
        resolved = which(algs{a});
        if isempty(resolved)
            error('ALDPGA:MissingAlgorithm', ...
                'Algorithm "%s" not found on MATLAB path.', algs{a});
        end
        algPaths.(algs{a}) = resolved;
    end

    % 2. Verify local CEC MEX binary and input_data directory
    mexPath = fullfile(dataParentDir, [mexName '.' mexext]);
    inputDataDir = fullfile(dataParentDir, 'input_data');
    if ~isfile(mexPath) || ~isfolder(inputDataDir)
        error('ALDPGA:MissingCecDependency', ...
            '%s requires local %s.%s and input_data/ in %s. See benchmarks/CEC_SETUP.md.', ...
            suiteYear, mexName, mexext, dataParentDir);
    end

    cd(dataParentDir);
    clear(mexName);
    resolvedMex = which(mexName);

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

    wrapperHandle = str2func(sprintf('%s_D%d', wrapperPrefix, opt.Dim));
    funcs = opt.Functions(:)';
    nFuncs = numel(funcs);
    nAlgs = numel(algs);

    bestMat  = zeros(nFuncs, nAlgs);
    meanMat  = zeros(nFuncs, nAlgs);
    stdMat   = zeros(nFuncs, nAlgs);
    worstMat = zeros(nFuncs, nAlgs);
    meanFeMat = zeros(nFuncs, nAlgs);
    funcLabels = "F" + string(funcs(:));
    rawRuns = struct();

    for fIdx = 1:nFuncs
        fNum = funcs(fIdx);
        [lb, ub, dim, fobj] = wrapperHandle(fNum);
        fKey = sprintf('F%d', fNum);

        for aIdx = 1:nAlgs
            algName = algs{aIdx};
            algHandle = str2func(algName);
            nRuns = opt.NumRuns;
            popSize = opt.PopSize;
            maxIter = opt.MaxIter;

            runFit = zeros(nRuns, 1);
            runX = zeros(nRuns, dim);
            runCurves = zeros(nRuns, maxIter);
            runFEs = zeros(nRuns, 1);

            if usePar
                parfor m = 1:nRuns
                    [rf, rx, rc, nFe] = runCecTrial( ...
                        algHandle, popSize, maxIter, lb, ub, dim, fobj, m, dataParentDir, mexName);
                    runFit(m) = rf;
                    runX(m, :) = rx;
                    runCurves(m, :) = rc;
                    runFEs(m) = nFe;
                end
            else
                for m = 1:nRuns
                    [rf, rx, rc, nFe] = runCecTrial( ...
                        algHandle, popSize, maxIter, lb, ub, dim, fobj, m, dataParentDir, mexName);
                    runFit(m) = rf;
                    runX(m, :) = rx;
                    runCurves(m, :) = rc;
                    runFEs(m) = nFe;
                end
            end

            bestMat(fIdx, aIdx) = min(runFit);
            meanMat(fIdx, aIdx) = mean(runFit);
            stdMat(fIdx, aIdx) = std(runFit, 0);
            worstMat(fIdx, aIdx) = max(runFit);
            meanFeMat(fIdx, aIdx) = mean(runFEs);

            rawRuns.(fKey).(algName) = struct( ...
                'runs', runFit, ...
                'solutions', runX, ...
                'curves', runCurves, ...
                'iterations', maxIter, ...
                'functionEvaluations', runFEs);
        end
    end

    tBest  = buildMetricTable(funcLabels, algs, bestMat);
    tMean  = buildMetricTable(funcLabels, algs, meanMat);
    tStd   = buildMetricTable(funcLabels, algs, stdMat);
    tWorst = buildMetricTable(funcLabels, algs, worstMat);

    isFullPaper = strcmp(modeStr, 'comparison') && ...
        numel(algs) == numel(paperAlgs) && isempty(setdiff(paperAlgs, algs)) && ...
        opt.PopSize == 30 && opt.MaxIter == 3000 && opt.NumRuns == 30;

    if ~isempty(outDir)
        if ~isfolder(outDir), mkdir(outDir); end
        baseTag = sprintf('%s_%dd', lower(suiteYear), opt.Dim);
        writetable(tBest,  fullfile(outDir, [baseTag '_best.csv']));
        writetable(tMean,  fullfile(outDir, [baseTag '_mean.csv']));
        writetable(tStd,   fullfile(outDir, [baseTag '_std.csv']));
        writetable(tWorst, fullfile(outDir, [baseTag '_worst.csv']));
    end

    results = struct( ...
        'suite', suiteYear, ...
        'dim', opt.Dim, ...
        'functions', funcs, ...
        'mode', modeStr, ...
        'isFullPaperComparison', isFullPaper, ...
        'algorithms', {algs}, ...
        'algorithmPaths', algPaths, ...
        'resolvedMexPath', resolvedMex, ...
        'dataParentDir', dataParentDir, ...
        'numRuns', opt.NumRuns, ...
        'popSize', opt.PopSize, ...
        'maxIter', opt.MaxIter, ...
        'useParallel', usePar, ...
        'matlabVersion', version, ...
        'platform', computer, ...
        'timestamp', char(datetime('now', 'Format', 'yyyy-MM-dd HH:mm:ss')), ...
        'bestTable', tBest, ...
        'meanTable', tMean, ...
        'stdTable', tStd, ...
        'worstTable', tWorst, ...
        'meanFunctionEvaluations', meanFeMat, ...
        'rawRuns', rawRuns, ...
        'outDir', outDir);
end

function [bestFit, bestX, curve, feCount] = runCecTrial( ...
        algHandle, popSize, maxIter, lb, ub, dim, fobj, seed, dataParentDir, mexName)
    if ~strcmpi(pwd, dataParentDir)
        cd(dataParentDir);
        clear(mexName);
    end
    rng(seed, 'twister');
    feCount = 0;
    function y = countedObj(x)
        feCount = feCount + 1;
        y = fobj(x);
    end
    [bestFit, bestX, curve] = algHandle(popSize, maxIter, lb, ub, dim, @countedObj);
end

function tbl = buildMetricTable(funcLabels, algs, mat)
    tbl = array2table(mat, 'VariableNames', algs);
    tbl.Func = funcLabels;
    tbl = movevars(tbl, 'Func', 'Before', 1);
end

function restoreRunEnv(origPath, origPwd, mexName)
    clear(mexName);
    cd(origPwd);
    path(origPath);
end

function [validDims, defaultDim, defaultFuncs, mexName, wrapperPrefix] = suiteDefaults(suiteYear)
    switch suiteYear
        case 'CEC2017'
            validDims = [10, 30, 50, 100];
            defaultDim = 50;
            defaultFuncs = [1, 3:30];
            mexName = 'cec17_func';
            wrapperPrefix = 'CEC17';
        case 'CEC2020'
            validDims = [10, 30, 50, 100];
            defaultDim = 50;
            defaultFuncs = 1:10;
            mexName = 'cec20_func';
            wrapperPrefix = 'CEC20';
        case 'CEC2022'
            validDims = [10, 20];
            defaultDim = 20;
            defaultFuncs = 1:12;
            mexName = 'cec22_func';
            wrapperPrefix = 'CEC22';
        otherwise
            error('ALDPGA:UnknownSuite', 'Unsupported CEC suite: %s', suiteYear);
    end
end
