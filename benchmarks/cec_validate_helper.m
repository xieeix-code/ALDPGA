function report = cec_validate_helper(suiteYear, yearDir, mexName, dims, funcIds, varargin)
% CEC_VALIDATE_HELPER  Validate CEC benchmark interfaces, local input_data
%   SHA-256 manifest, MEX directory-switch reloading, and fixed-input
%   numerical regression against benchmarks/cec_reference_values.csv.
%
%   Name-Value Options:
%     'InputDir' - Optional override for the local input_data parent folder
%                  containing input_data/ and mex file (default: yearDir).

    p = inputParser;
    addParameter(p, 'InputDir', yearDir, @(v) ischar(v) || isstring(v));
    parse(p, varargin{:});
    dataParentDir = char(p.Results.InputDir);

    benchDir = fileparts(yearDir);
    manifestPath = fullfile(benchDir, 'cec_input_manifest.csv');
    refPath = fullfile(benchDir, 'cec_reference_values.csv');

    % 1. Verify own dimension wrapper files exist and headers match filenames
    prefix = suitePrefix(suiteYear);
    wrappersOK = true;
    wrapperNotes = {};
    for d = dims
        wName = sprintf('%s_D%d', prefix, d);
        wFile = fullfile(yearDir, [wName '.m']);
        if ~isfile(wFile)
            wrappersOK = false;
            wrapperNotes{end+1} = sprintf('missing %s.m', wName); %#ok<AGROW>
        else
            txt = fileread(wFile);
            tok = regexp(txt, '(?m)^\s*function\s+[^=\r\n]*=\s*([A-Za-z_]\w*)\s*\(', 'tokens', 'once');
            if isempty(tok) || ~strcmp(tok{1}, wName)
                wrappersOK = false;
                wrapperNotes{end+1} = sprintf('header mismatch in %s.m', wName); %#ok<AGROW>
            end
        end
    end

    % 2. Audit local input_data/*.txt against cec_input_manifest.csv
    inputDataDir = fullfile(dataParentDir, 'input_data');
    inputPresent = isfolder(inputDataDir);
    missingFiles = {};
    extraFiles = {};
    hashMismatches = {};
    manifestCount = 0;

    if isfile(manifestPath)
        mTbl = readtable(manifestPath, 'Delimiter', ',', 'ReadVariableNames', true, ...
            'Format', '%s%s%s%f%s', 'TextType', 'string', 'VariableNamingRule', 'preserve');
        mSub = mTbl(string(mTbl.year) == string(suiteYear), :);
        manifestCount = height(mSub);
        if inputPresent
            expectedNames = cellstr(mSub.filename);
            expectedHashes = lower(cellstr(mSub.sha256));
            actualListing = dir(fullfile(inputDataDir, '*.txt'));
            actualNames = {actualListing.name};

            missingFiles = setdiff(expectedNames, actualNames);
            extraFiles = setdiff(actualNames, expectedNames);

            [isPres, loc] = ismember(expectedNames, actualNames);
            for k = 1:numel(expectedNames)
                if isPres(k)
                    fPath = fullfile(inputDataDir, actualNames{loc(k)});
                    gotHash = fileSha256(fPath);
                    if ~strcmpi(gotHash, expectedHashes{k})
                        hashMismatches{end+1} = sprintf('%s (got %s, exp %s)', ...
                            expectedNames{k}, gotHash(1:12), expectedHashes{k}(1:12)); %#ok<AGROW>
                    end
                end
            end
        else
            missingFiles = cellstr(mSub.filename);
        end
    end

    manifestExactMatch = inputPresent && manifestCount > 0 && ...
        isempty(missingFiles) && isempty(extraFiles) && isempty(hashMismatches);

    % 3. Check local MEX binary and run fixed-input numerical regression
    mexFile = fullfile(dataParentDir, [mexName '.' mexext]);
    mexPresent = isfile(mexFile);
    regressionStatus = 'not_run_missing_local_mex_or_data';
    refChecked = 0;
    refFailed = 0;
    maxAbsErr = NaN;
    maxRelErr = NaN;
    reloadVerified = false;
    resolvedMexPath = '';

    if mexPresent && inputPresent && isempty(missingFiles)
        origPath = path;
        origPwd = pwd;
        cleanupEnv = onCleanup(@() restoreEnv(origPath, origPwd, mexName)); %#ok<NASGU>

        addpath(yearDir, '-begin');
        if ~strcmpi(dataParentDir, yearDir)
            addpath(dataParentDir, '-begin');
        end
        cd(dataParentDir);
        clear(mexName);
        resolvedMexPath = which(mexName);
        mexHandle = str2func(mexName);

        % Reload verification across a directory switch
        xReload = linspace(-10, 10, dims(1))';
        vBefore = mexHandle(xReload, funcIds(1));
        cd(benchDir);
        clear(mexName);
        cd(dataParentDir);
        vAfter = mexHandle(xReload, funcIds(1));
        reloadVerified = isfinite(vBefore) && isequal(vBefore, vAfter);

        if isfile(refPath)
            refTbl = readtable(refPath, 'Delimiter', ',', 'ReadVariableNames', true, ...
                'Format', '%s%f%f%s%f%s%s%f%f', 'TextType', 'string', 'VariableNamingRule', 'preserve');
            rSub = refTbl(string(refTbl.year) == string(suiteYear), :);
            if height(rSub) > 0
                maxAbsErr = 0;
                maxRelErr = 0;
                for i = 1:height(rSub)
                    dVal = double(rSub.dim(i));
                    fVal = double(rSub.func_id(i));
                    expVal = double(rSub.reference_value(i));
                    absTol = double(rSub.abs_tol(i));
                    relTol = double(rSub.rel_tol(i));

                    xProbe = linspace(-10, 10, dVal)';
                    gotVal = mexHandle(xProbe, fVal);
                    aErr = abs(gotVal - expVal);
                    rErr = aErr / max(1e-300, abs(expVal));
                    maxAbsErr = max(maxAbsErr, aErr);
                    maxRelErr = max(maxRelErr, rErr);
                    refChecked = refChecked + 1;
                    if ~isfinite(gotVal) || (aErr > absTol && rErr > relTol)
                        refFailed = refFailed + 1;
                    end
                end
                if refFailed == 0
                    regressionStatus = 'passed';
                else
                    regressionStatus = 'failed';
                end
            else
                regressionStatus = 'no_reference_rows';
            end
        else
            regressionStatus = 'missing_reference_file';
        end
    end

    report = struct( ...
        'suite', suiteYear, ...
        'platform', computer, ...
        'matlabVersion', version, ...
        'interfacesReady', wrappersOK, ...
        'interfaceNotes', {wrapperNotes}, ...
        'dataParentDir', dataParentDir, ...
        'mexPresent', mexPresent, ...
        'resolvedMexPath', resolvedMexPath, ...
        'inputDataPresent', inputPresent, ...
        'manifestExpectedCount', manifestCount, ...
        'manifestExactMatch', manifestExactMatch, ...
        'missingInputFiles', {missingFiles}, ...
        'extraInputFiles', {extraFiles}, ...
        'hashMismatches', {hashMismatches}, ...
        'reloadVerified', reloadVerified, ...
        'regressionStatus', regressionStatus, ...
        'refChecked', refChecked, ...
        'refFailed', refFailed, ...
        'maxAbsErr', maxAbsErr, ...
        'maxRelErr', maxRelErr);
end

function p = suitePrefix(suiteYear)
    switch suiteYear
        case 'CEC2017', p = 'CEC17';
        case 'CEC2020', p = 'CEC20';
        case 'CEC2022', p = 'CEC22';
        otherwise
            error('ALDPGA:UnknownSuite', 'Unknown CEC suite: %s', suiteYear);
    end
end

function restoreEnv(origPath, origPwd, mexName)
    clear(mexName);
    cd(origPwd);
    path(origPath);
end

function hexStr = fileSha256(filePath)
    md = java.security.MessageDigest.getInstance('SHA-256');
    fid = fopen(filePath, 'rb');
    if fid == -1
        error('ALDPGA:ReadFailed', 'Cannot read file: %s', filePath);
    end
    cleanupFid = onCleanup(@() fclose(fid)); %#ok<NASGU>
    bytes = fread(fid, Inf, '*uint8');
    md.update(bytes);
    digest = typecast(md.digest(), 'uint8');
    hexStr = lower(sprintf('%02x', digest));
end
