function report = verify_aldpga()
% VERIFY_ALDPGA  Shared verification script for Stage 1 ALDPGA release.
%
%   Run identically in batch mode or an interactive MATLAB session:
%     matlab -batch "run(fullfile('tests', 'verify_aldpga.m'))"
%
%   Checks:
%     1. Path resolution (no shadowing of ALDPGA or initialization).
%     2. initialization.m with scalar and per-dimension row-vector bounds
%        (size, bounds, exact values, and RNG stream state).
%     3. Minimal ALDPGA run (rng(42,'twister'), N=30, dim=10, T=50,
%        bounds=[-5,5], f(x)=1+sum(x.^2)) plus determinism re-run.
%     4. Vector-bound ALDPGA smoke test.
%     5. Diagnostic checks for the two documented published numerical risks
%        (zero-fitness denominator and beta=-1 in Mantegna's Levy formula).
%
%   Logs are written to outputs/verify_aldpga_log.txt (ignored by Git).

    thisDir = fileparts(mfilename('fullpath'));
    rootDir = fileparts(thisDir);
    algDir = fullfile(rootDir, 'algorithms');
    outDir = fullfile(rootDir, 'outputs');

    if ~isfolder(outDir)
        mkdir(outDir);
    end
    logFile = fullfile(outDir, 'verify_aldpga_log.txt');
    fid = fopen(logFile, 'w', 'n', 'UTF-8');
    if fid == -1
        error('ALDPGA:LogOpenFailed', 'Cannot open log file for writing: %s', logFile);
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

    try
        addpath(rootDir, '-begin');
        setup();

        logMsg('=== ALDPGA Stage 1 Verification ===');
        logMsg('Timestamp      : %s', char(datetime('now', 'Format', 'yyyy-MM-dd HH:mm:ss')));
        logMsg('MATLAB version : %s', version);
        logMsg('Platform       : %s', computer);
        logMsg('Stats Toolbox  : license=%d, random=%s', ...
            license('test', 'Statistics_Toolbox'), which('random'));

        % 1. Path shadowing checks
        aldpgaPaths = which('ALDPGA', '-all');
        initPaths = which('initialization', '-all');
        expectedAldpga = fullfile(algDir, 'ALDPGA.m');
        expectedInit = fullfile(algDir, 'initialization.m');

        logMsg('which ALDPGA -all:');
        for k = 1:numel(aldpgaPaths)
            logMsg('  [%d] %s', k, aldpgaPaths{k});
        end
        logMsg('which initialization -all:');
        for k = 1:numel(initPaths)
            logMsg('  [%d] %s', k, initPaths{k});
        end

        check(~isempty(aldpgaPaths) && strcmpi(aldpgaPaths{1}, expectedAldpga), ...
            'ALDPGA resolves to repository algorithms/ALDPGA.m');
        check(~isempty(initPaths) && strcmpi(initPaths{1}, expectedInit), ...
            'initialization resolves to repository algorithms/initialization.m');

        % 2. initialization.m verification (scalar and row-vector bounds)
        seed = 42;
        N = 30;
        dim = 10;

        % 2a. Scalar bounds
        lbS = -5;
        ubS = 5;
        rng(seed, 'twister');
        X_scalar = initialization(N, dim, ubS, lbS);
        state_scalar = rng;

        rng(seed, 'twister');
        X_ref_scalar = rand(N, dim) .* (ubS - lbS) + lbS;
        state_ref_scalar = rng;

        scalarMaxDiff = max(abs(X_scalar(:) - X_ref_scalar(:)));
        check(isequal(size(X_scalar), [N, dim]) && all(isfinite(X_scalar(:))), ...
            'initialization scalar bounds: size and finiteness');
        check(all(X_scalar(:) >= lbS) && all(X_scalar(:) <= ubS), ...
            'initialization scalar bounds: range check');
        check(scalarMaxDiff == 0 && isequal(state_scalar, state_ref_scalar), ...
            sprintf('initialization scalar bounds: exact match (maxDiff=%g) and RNG state match', scalarMaxDiff));

        % 2b. Per-dimension row-vector bounds (compare against per-column loop)
        lbV = -(1:dim);
        ubV = 2 * (1:dim);
        rng(seed, 'twister');
        X_vec = initialization(N, dim, ubV, lbV);
        state_vec = rng;

        rng(seed, 'twister');
        X_ref_vec = zeros(N, dim);
        for d = 1:dim
            X_ref_vec(:, d) = rand(N, 1) .* (ubV(d) - lbV(d)) + lbV(d);
        end
        state_ref_vec = rng;

        vecMaxDiff = max(abs(X_vec(:) - X_ref_vec(:)));
        inVecBounds = all(all(X_vec >= lbV)) && all(all(X_vec <= ubV));
        check(isequal(size(X_vec), [N, dim]) && all(isfinite(X_vec(:))), ...
            'initialization vector bounds: size and finiteness');
        check(inVecBounds, ...
            'initialization vector bounds: per-dimension range check');
        check(vecMaxDiff == 0 && isequal(state_vec, state_ref_vec), ...
            sprintf('initialization vector bounds: exact match (maxDiff=%g) and RNG state match', vecMaxDiff));

        % 2c. Invalid bound guard
        errCaught = false;
        try
            initialization(N, dim, -10, 10);
        catch
            errCaught = true;
        end
        check(errCaught, 'initialization rejects inverted bounds (lb > ub)');

        % 3. Minimal ALDPGA test (exact specification from plan)
        T = 50;
        fobj = @(x) 1 + sum(x .^ 2);

        rng(seed, 'twister');
        [Fbest, Xbest, CNVG] = ALDPGA(N, T, lbS, ubS, dim, fobj);
        state_run1 = rng;

        fReeval = fobj(Xbest);
        logMsg('Minimal run (seed=%d, N=%d, dim=%d, T=%d): Fbest=%.12g, reEval=%.12g, CNVG(1)=%.12g, CNVG(end)=%.12g', ...
            seed, N, dim, T, Fbest, fReeval, CNVG(1), CNVG(end));

        check(isequal(size(Xbest), [1, dim]) && all(isfinite(Xbest)), ...
            'Minimal run: Xbest is 1-by-10 and finite');
        check(all(Xbest >= lbS) && all(Xbest <= ubS), ...
            'Minimal run: Xbest lies within [-5, 5]');
        check(isequal(size(CNVG), [1, T]) && all(isfinite(CNVG)), ...
            'Minimal run: CNVG is 1-by-50 and finite');
        check(all(diff(CNVG) <= 0), ...
            'Minimal run: CNVG is monotonically non-increasing');
        check(CNVG(end) == Fbest, ...
            'Minimal run: CNVG(end) equals Fbest');
        check(abs(fReeval - Fbest) <= 1e-12, ...
            sprintf('Minimal run: fobj(Xbest) matches Fbest (diff=%g)', abs(fReeval - Fbest)));

        % Determinism re-run
        rng(seed, 'twister');
        [Fbest2, Xbest2, CNVG2] = ALDPGA(N, T, lbS, ubS, dim, fobj);
        state_run2 = rng;
        check(isequal(Fbest, Fbest2) && isequal(Xbest, Xbest2) && isequal(CNVG, CNVG2) && isequal(state_run1, state_run2), ...
            'Minimal run: fixed-seed determinism (Fbest, Xbest, CNVG, RNG state)');

        % 4. Vector-bound ALDPGA smoke test
        lbSmoke = -5 - 0.5 * (0:dim-1);
        ubSmoke = 1:dim;
        rng(seed, 'twister');
        [Fs, Xs, Cs] = ALDPGA(20, 10, lbSmoke, ubSmoke, dim, fobj);
        check(isequal(size(Xs), [1, dim]) && all(Xs >= lbSmoke) && all(Xs <= ubSmoke) && ...
              all(isfinite(Cs)) && all(diff(Cs) <= 0) && Cs(end) == Fs && abs(fobj(Xs) - Fs) <= 1e-12, ...
            'Vector-bound ALDPGA smoke test');

        % 5. Diagnostics for the two documented published numerical risks
        logMsg('--- Published Numerical Risk Diagnostics (informational, behavior preserved in Stage 1) ---');

        % Risk 1: Zero denominator when Fbest == 0 (published line 111)
        zeroRatioExpr = mean(zeros(1, 5)) / 0 + 1e-8;
        rng(seed, 'twister');
        [Fz, Xz, Cz] = ALDPGA(10, 5, -1, 1, 5, @(x) 0);
        logMsg('[DIAG] Risk 1 (zero denominator): mean(zeros)/0 + 1e-8 = %g; constant-zero run Fbest=%g, allFinite(Xbest)=%d, allFinite(CNVG)=%d', ...
            zeroRatioExpr, Fz, all(isfinite(Xz)), all(isfinite(Cz)));

        % Risk 2: beta = -1 passed into Mantegna Levy formula (published lines 368, 493-495)
        betaNeg = -1;
        numNeg = gamma(1 + betaNeg) * sin(pi * betaNeg / 2);
        denNeg = gamma((1 + betaNeg) / 2) * betaNeg * 2^((betaNeg - 1) / 2);
        sigmaNeg = (numNeg / denNeg)^(1 / betaNeg);
        logMsg('[DIAG] Risk 2 (Levy beta=-1): gamma(0)=%g, num=%g, den=%g, sigma_u=%g (in-loop beta=-1 coverage inside ALDPGA.m: not instrumented in Stage 1)', ...
            gamma(0), numNeg, denNeg, sigmaNeg);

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
        error('ALDPGA:VerificationFailed', 'ALDPGA verification failed with %d error(s). See %s', numel(failures), logFile);
    end
end
