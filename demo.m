function result = demo()
% DEMO  Run a minimal standalone ALDPGA example on a 10D shifted sphere.
%
%   demo() configures the repository path from its own location, fixes the
%   random seed for reproducibility, runs ALDPGA, and prints a summary.
%
%   result = demo() returns a struct containing Fbest, Xbest, CNVG, and
%   run metadata.

    rootDir = fileparts(mfilename('fullpath'));
    addpath(rootDir, '-begin');
    setup();

    seed = 42;
    N = 30;
    dim = 10;
    T = 50;
    lb = -5;
    ub = 5;
    fobj = @(x) 1 + sum(x .^ 2);

    rng(seed, 'twister');
    tStart = tic;
    [Fbest, Xbest, CNVG] = ALDPGA(N, T, lb, ub, dim, fobj);
    elapsedSec = toc(tStart);

    fCheck = fobj(Xbest);
    fprintf('=== ALDPGA Minimal Standalone Demo ===\n');
    fprintf('MATLAB version : %s\n', version);
    fprintf('Random seed    : %d (twister)\n', seed);
    fprintf('Settings       : N=%d, dim=%d, T=%d, bounds=[%g, %g]\n', N, dim, T, lb, ub);
    fprintf('Best fitness   : %.12g (re-evaluated: %.12g)\n', Fbest, fCheck);
    fprintf('Elapsed time   : %.4f s\n', elapsedSec);

    if nargout > 0
        result = struct( ...
            'seed', seed, ...
            'N', N, ...
            'dim', dim, ...
            'T', T, ...
            'lb', lb, ...
            'ub', ub, ...
            'Fbest', Fbest, ...
            'Xbest', Xbest, ...
            'CNVG', CNVG, ...
            'reEvaluatedFbest', fCheck, ...
            'elapsedSec', elapsedSec);
    end
end
