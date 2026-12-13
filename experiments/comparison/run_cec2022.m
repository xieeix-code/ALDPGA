function results = run_cec2022(varargin)
% RUN_CEC2022  Run ALDPGA (standalone) or multi-algorithm comparison on CEC2022.
%
%   results = RUN_CEC2022('Dim', 20, 'Mode', 'standalone', ...)
%   Supported dimensions: 10, 20 (default).
%   Default functions: F1..F12.
%   Paper protocol: Dim=20, PopSize=30, MaxIter=3000, NumRuns=30,
%   rng(m, 'twister'). Outputs are written to outputs/comparison/.
%
%   See run_cec_suite, benchmarks/CEC_SETUP.md, and
%   algorithms/baselines/README.md for local dependency setup.

    results = run_cec_suite('CEC2022', varargin{:});
end
