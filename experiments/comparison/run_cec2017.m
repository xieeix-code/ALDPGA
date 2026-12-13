function results = run_cec2017(varargin)
% RUN_CEC2017  Run ALDPGA (standalone) or multi-algorithm comparison on CEC2017.
%
%   results = RUN_CEC2017('Dim', 50, 'Mode', 'standalone', ...)
%   Supported dimensions: 10, 30, 50 (default), 100.
%   Default functions: F1, F3..F30 (F2 excluded).
%   Paper protocol: Dim=50 or 100, PopSize=30, MaxIter=3000, NumRuns=30,
%   rng(m, 'twister'). Outputs are written to outputs/comparison/.
%
%   See run_cec_suite, benchmarks/CEC_SETUP.md, and
%   algorithms/baselines/README.md for local dependency setup.

    results = run_cec_suite('CEC2017', varargin{:});
end
