function report = validate_baselines(requestedAlgs, externalDir)
% VALIDATE_BASELINES  Verify locally registered baseline algorithms against
%   the unified ALDPGA contract on both scalar and row-vector bounds.
%
%   report = VALIDATE_BASELINES() registers and tests all available
%   baselines under algorithms/baselines/external/.
%
%   report = VALIDATE_BASELINES(requestedAlgs, externalDir) tests a
%   specific subset and/or external directory.
%
%   Checks per available baseline:
%     - Contract call: [BestFit, BestPos, ConvCurve] = Alg(N, T, lb, ub, dim, fobj)
%     - Scalar bounds ([-5, 5]) and heterogeneous 1-by-dim row bounds
%     - Output dimensions, finiteness, box-bound satisfaction, and fobj match
%     - Static diagnostics for known historical issues: PSO2 declaration
%       mismatch and RIME normr (Deep Learning Toolbox) dependency.

    thisDir = fileparts(mfilename('fullpath'));
    rootDir = fileparts(fileparts(thisDir));
    addpath(fullfile(rootDir, 'algorithms'), '-begin');

    if nargin < 1, requestedAlgs = {}; end
    if nargin < 2, externalDir = ''; end

    reg = register_baselines(requestedAlgs, externalDir);

    N = 10;
    T = 5;
    dim = 4;
    lbS = -5; ubS = 5;
    lbV = [-5, -4, -3, -2];
    ubV = [2, 3, 4, 5];
    fobj = @(x) 1 + sum(x .^ 2);

    nReq = numel(reg.requested);
    Algorithm = strings(nReq, 1);
    Present = false(nReq, 1);
    ScalarOK = false(nReq, 1);
    VectorOK = false(nReq, 1);
    HeaderOK = false(nReq, 1);
    Notes = strings(nReq, 1);

    for k = 1:nReq
        alg = reg.requested{k};
        Algorithm(k) = string(alg);
        filePath = reg.resolvedPaths.(alg);

        if isempty(filePath)
            Notes(k) = "missing in external/";
            continue;
        end
        Present(k) = true;
        noteList = {};

        % Static source checks (function name match & normr dependency)
        src = fileread(filePath);
        declTok = regexp(src, '(?m)^\s*function\s+[^=\r\n]*=\s*([A-Za-z_]\w*)\s*\(', 'tokens', 'once');
        if ~isempty(declTok) && strcmp(declTok{1}, alg)
            HeaderOK(k) = true;
        elseif ~isempty(declTok)
            noteList{end+1} = sprintf('header declares %s instead of %s', declTok{1}, alg); %#ok<AGROW>
        else
            noteList{end+1} = 'function declaration not parsed'; %#ok<AGROW>
        end

        if ~isempty(regexp(src, '\bnormr\s*\(', 'once'))
            hasDlt = license('test', 'Neural_Network_Toolbox') && ~isempty(which('normr'));
            noteList{end+1} = sprintf('uses normr() [Deep Learning Toolbox available=%d]', hasDlt); %#ok<AGROW>
        end

        algHandle = str2func(alg);

        % 1. Scalar bounds check
        try
            rng(42, 'twister');
            [fb, xb, cv] = algHandle(N, T, lbS, ubS, dim, fobj);
            okS = isscalar(fb) && isfinite(fb) && ...
                  isequal(size(xb), [1, dim]) && all(isfinite(xb)) && ...
                  all(xb >= lbS) && all(xb <= ubS) && ...
                  numel(cv) == T && all(isfinite(cv(:))) && ...
                  abs(fobj(xb) - fb) <= 1e-9 * max(1, abs(fb));
            ScalarOK(k) = okS;
            if ~okS
                noteList{end+1} = 'scalar output/bound assertion failed'; %#ok<AGROW>
            end
        catch ME
            noteList{end+1} = sprintf('scalar error: %s', ME.message); %#ok<AGROW>
        end

        % 2. Row-vector bounds check
        try
            rng(42, 'twister');
            [fb, xb, cv] = algHandle(N, T, lbV, ubV, dim, fobj);
            okV = isscalar(fb) && isfinite(fb) && ...
                  isequal(size(xb), [1, dim]) && all(isfinite(xb)) && ...
                  all(xb >= lbV) && all(xb <= ubV) && ...
                  numel(cv) == T && all(isfinite(cv(:))) && ...
                  abs(fobj(xb) - fb) <= 1e-9 * max(1, abs(fb));
            VectorOK(k) = okV;
            if ~okV
                noteList{end+1} = 'vector output/bound assertion failed'; %#ok<AGROW>
            end
        catch ME
            noteList{end+1} = sprintf('vector error: %s', ME.message); %#ok<AGROW>
        end

        if isempty(noteList)
            Notes(k) = "ok";
        else
            Notes(k) = string(strjoin(noteList, '; '));
        end
    end

    summaryTable = table(Algorithm, Present, HeaderOK, ScalarOK, VectorOK, Notes);
    allPresentValid = all(ScalarOK(Present) & VectorOK(Present) & HeaderOK(Present));

    report = struct( ...
        'registration', reg, ...
        'summary', summaryTable, ...
        'allPresentValid', allPresentValid, ...
        'numPresent', sum(Present), ...
        'numPassedBoth', sum(Present & ScalarOK & VectorOK & HeaderOK));
end
