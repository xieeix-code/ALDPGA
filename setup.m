function rootDir = setup()
% SETUP  Add ALDPGA repository source directories to the MATLAB search path.
%
%   setup() locates the repository root relative to this file and adds all
%   Stage 1 and Stage 2 source directories to the MATLAB path while keeping
%   algorithms/ at the highest precedence (so repository ALDPGA.m and
%   initialization.m cannot be shadowed).
%
%   Note: Third-party baselines under algorithms/baselines/external/ are
%   NOT added automatically; call register_baselines() explicitly when
%   running multi-algorithm comparisons. To compile local CEC MEX files,
%   invoke the year-specific script by path, e.g.:
%     run(fullfile('benchmarks', 'CEC2017', 'build_mex.m'))
%
%   rootDir = setup() also returns the resolved repository root path.

    rootDir = fileparts(mfilename('fullpath'));
    algDir = fullfile(rootDir, 'algorithms');

    if ~isfolder(algDir)
        error('ALDPGA:MissingAlgorithmsDir', ...
            'Expected directory not found: %s', algDir);
    end

    relDirs = { ...
        fullfile('algorithms', 'baselines'), ...
        'benchmarks', ...
        fullfile('benchmarks', 'CEC2017'), ...
        fullfile('benchmarks', 'CEC2020'), ...
        fullfile('benchmarks', 'CEC2022'), ...
        fullfile('benchmarks', 'engineering'), ...
        fullfile('experiments', 'comparison'), ...
        fullfile('experiments', 'engineering'), ...
        fullfile('experiments', 'statistics', 'wilcoxon_friedman'), ...
        fullfile('experiments', 'statistics', 'order_of_magnitude'), ...
        'analysis'};

    added = {};
    for k = 1:numel(relDirs)
        d = fullfile(rootDir, relDirs{k});
        if isfolder(d)
            addpath(d, '-begin');
            added{end+1} = d; %#ok<AGROW>
        end
    end

    % Prepend core algorithms/ last so it holds #1 path precedence
    addpath(algDir, '-begin');
    added = [{algDir}, added];

    if nargout == 0
        fprintf('ALDPGA paths configured (%d folders; root: %s)\n', numel(added), rootDir);
        clear rootDir;
    end
end
