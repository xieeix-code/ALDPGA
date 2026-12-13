function rootDir = setup()
% SETUP  Add the ALDPGA repository source directories to the MATLAB path.
%
%   setup() locates the repository root relative to this file and prepends
%   the algorithms/ directory to the MATLAB search path.
%
%   rootDir = setup() also returns the resolved repository root path.

    rootDir = fileparts(mfilename('fullpath'));
    algDir = fullfile(rootDir, 'algorithms');

    if ~isfolder(algDir)
        error('ALDPGA:MissingAlgorithmsDir', ...
            'Expected directory not found: %s', algDir);
    end

    addpath(algDir, '-begin');

    if nargout == 0
        fprintf('ALDPGA path configured: %s\n', algDir);
        clear rootDir;
    end
end
