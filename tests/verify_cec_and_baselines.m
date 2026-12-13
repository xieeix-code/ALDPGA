function report = verify_cec_and_baselines()
% VERIFY_CEC_AND_BASELINES  Verification suite for Stage 2 Commit 3:
%   1. Empty-dependency checks (clean repository without local CEC MEX/data
%      or external third-party baselines): wrappers, headers, 547-file
%      manifest, 180-row reference table, baseline registry, and validators.
%   2. Missing-dependency error handling (explicit errors when requesting
%      missing baselines or missing CEC MEX/input_data).
%   3. Local-dependency checks (run automatically if local CEC MEX/data or
%      external baselines are present; explicitly logged as skipped when
%      absent in a clean repository checkout).
%
%   Logs are written to outputs/verify_cec_and_baselines_log.txt.

    thisDir = fileparts(mfilename('fullpath'));
    rootDir = fileparts(thisDir);
    outDir = fullfile(rootDir, 'outputs');
    if ~isfolder(outDir), mkdir(outDir); end
    logFile = fullfile(outDir, 'verify_cec_and_baselines_log.txt');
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
        addpath(fullfile(rootDir, 'algorithms', 'baselines'), '-begin');
        addpath(fullfile(rootDir, 'benchmarks'), '-begin');
        addpath(fullfile(rootDir, 'benchmarks', 'CEC2017'), '-begin');
        addpath(fullfile(rootDir, 'benchmarks', 'CEC2020'), '-begin');
        addpath(fullfile(rootDir, 'benchmarks', 'CEC2022'), '-begin');
        addpath(fullfile(rootDir, 'experiments', 'comparison'), '-begin');

        logMsg('=== ALDPGA Stage 2 Commit 3 Verification (CEC & Baselines) ===');
        logMsg('Timestamp      : %s', char(datetime('now', 'Format', 'yyyy-MM-dd HH:mm:ss')));
        logMsg('MATLAB version : %s (%s)', version, computer);

        % -----------------------------------------------------------------
        % 1. Own CEC dimension wrappers (exact function declarations & bounds)
        % -----------------------------------------------------------------
        wrapperSpecs = { ...
            'CEC17_D10', 10, 1; 'CEC17_D30', 30, 1; 'CEC17_D50', 50, 1; 'CEC17_D100', 100, 1; ...
            'CEC20_D10', 10, 1; 'CEC20_D30', 30, 1; 'CEC20_D50', 50, 1; 'CEC20_D100', 100, 1; ...
            'CEC22_D10', 10, 1; 'CEC22_D20', 20, 1};
        for k = 1:size(wrapperSpecs, 1)
            wName = wrapperSpecs{k, 1};
            expDim = wrapperSpecs{k, 2};
            fId = wrapperSpecs{k, 3};
            [lb, ub, dim, fobj] = feval(wName, fId);
            check(lb == -100 && ub == 100 && dim == expDim && isa(fobj, 'function_handle'), ...
                sprintf('Wrapper %s: returns [-100, 100], dim=%d, handle', wName, expDim));
        end

        % Verify CEC2017 excludes F2 explicitly
        f2Rejected = false;
        try
            CEC17_D50(2);
        catch ME
            f2Rejected = strcmp(ME.identifier, 'ALDPGA:ExcludedFunction');
        end
        check(f2Rejected, 'CEC17_D50 explicitly rejects excluded function F2');

        % -----------------------------------------------------------------
        % 2. Manifest (547 rows) and Reference table (180 rows) integrity
        % -----------------------------------------------------------------
        mTbl = readtable(fullfile(rootDir, 'benchmarks', 'cec_input_manifest.csv'), ...
            'Delimiter', ',', 'ReadVariableNames', true, 'Format', '%s%s%s%f%s', ...
            'TextType', 'string', 'VariableNamingRule', 'preserve');
        check(height(mTbl) == 547 && ...
              sum(string(mTbl.year) == "CEC2017") == 328 && ...
              sum(string(mTbl.year) == "CEC2020") == 165 && ...
              sum(string(mTbl.year) == "CEC2022") == 54, ...
            sprintf('cec_input_manifest.csv has 547 rows (328/165/54; actual=%d)', height(mTbl)));
        check(all(strlength(string(mTbl.sha256)) == 64), 'cec_input_manifest.csv SHA-256 hashes all 64 hex chars');

        refFile = fullfile(rootDir, 'benchmarks', 'cec_reference_values.csv');
        if isfile(refFile)
            rTbl = readtable(refFile, 'Delimiter', ',', 'ReadVariableNames', true, ...
                'Format', '%s%f%f%s%f%s%s%f%f', 'TextType', 'string', 'VariableNamingRule', 'preserve');
            check(height(rTbl) == 180 && all(isfinite(double(rTbl.reference_value))), ...
                sprintf('cec_reference_values.csv has 180 finite reference rows (actual=%d)', height(rTbl)));
        else
            logMsg('[INFO] cec_reference_values.csv not yet generated.');
        end

        % -----------------------------------------------------------------
        % 3. Empty-dependency & missing-dependency checks
        % -----------------------------------------------------------------
        emptyExtDir = fullfile(outDir, 'empty_ext_check_nonexistent');
        regEmpty = register_baselines([], emptyExtDir);
        check(isempty(regEmpty.available) && numel(regEmpty.missing) == 9 && ...
              strcmp(regEmpty.modeRecommendation, 'standalone'), ...
            'Empty external dir cleanly reports 9 missing baselines & recommends standalone');

        valEmpty = validate_baselines([], emptyExtDir);
        check(valEmpty.numPresent == 0 && height(valEmpty.summary) == 9, ...
            'validate_baselines handles empty external dir without error');

        % Missing baseline in comparison mode must throw explicit error
        missBaseErr = false;
        try
            run_cec2017('Dim', 10, 'Functions', 1, 'Mode', 'comparison', ...
                'Algorithms', {'ALDPGA', 'NonExistentAlg'}, ...
                'ExternalBaselineDir', emptyExtDir, 'OutDir', '');
        catch ME
            missBaseErr = strcmp(ME.identifier, 'ALDPGA:MissingBaselines');
        end
        check(missBaseErr, 'run_cec2017 comparison mode throws explicit error on missing baseline');

        % Missing CEC MEX/input_data in standalone mode must throw explicit error
        missCecErr = false;
        try
            run_cec2022('Dim', 10, 'Functions', 1, 'Mode', 'standalone', ...
                'InputDir', emptyExtDir, 'OutDir', '');
        catch ME
            missCecErr = strcmp(ME.identifier, 'ALDPGA:MissingCecDependency');
        end
        check(missCecErr, 'run_cec2022 throws explicit error when local MEX/input_data missing');

        % -----------------------------------------------------------------
        % 4. Per-year validators in repo default state (interfaces ready,
        %    local data status reported honestly without crashing)
        % -----------------------------------------------------------------
        v17 = validate_cec2017();
        v20 = validate_cec2020();
        v22 = validate_cec2022();
        check(v17.interfacesReady && v20.interfacesReady && v22.interfacesReady, ...
            'validate_cec2017/2020/2022 all report interfacesReady=true');
        logMsg('[INFO] Local repo CEC state: CEC2017(mex=%d,data=%d,reg=%s), CEC2020(mex=%d,data=%d,reg=%s), CEC2022(mex=%d,data=%d,reg=%s)', ...
            v17.mexPresent, v17.inputDataPresent, v17.regressionStatus, ...
            v20.mexPresent, v20.inputDataPresent, v20.regressionStatus, ...
            v22.mexPresent, v22.inputDataPresent, v22.regressionStatus);

        if v17.mexPresent && v17.inputDataPresent
            check(v17.manifestExactMatch && v17.reloadVerified && strcmp(v17.regressionStatus, 'passed'), ...
                'Local CEC2017 manifest, reload, and regression passed');
        end
        if v20.mexPresent && v20.inputDataPresent
            check(v20.manifestExactMatch && v20.reloadVerified && strcmp(v20.regressionStatus, 'passed'), ...
                'Local CEC2020 manifest, reload, and regression passed');
        end
        if v22.mexPresent && v22.inputDataPresent
            check(v22.manifestExactMatch && v22.reloadVerified && strcmp(v22.regressionStatus, 'passed'), ...
                'Local CEC2022 manifest, reload, and regression passed');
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
        error('ALDPGA:CecBaselineVerificationFailed', ...
            'CEC/baseline verification failed with %d error(s). See %s', numel(failures), logFile);
    end
end
