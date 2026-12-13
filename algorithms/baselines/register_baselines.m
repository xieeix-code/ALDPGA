function reg = register_baselines(requestedAlgs, externalDir)
% REGISTER_BASELINES  Register locally configured third-party baseline
%   algorithms strictly from algorithms/baselines/external/.
%
%   reg = REGISTER_BASELINES() checks all 9 paper baselines in the default
%   local folder algorithms/baselines/external/.
%
%   reg = REGISTER_BASELINES(requestedAlgs, externalDir) checks a specific
%   baseline subset and/or overrides the local external folder.
%
%   Outputs:
%     reg - Struct containing externalDir, requested, available, missing,
%           shadowed, resolvedPaths (struct), and modeRecommendation
%           ('standalone' | 'partial_comparison' | 'full_comparison').

    thisDir = fileparts(mfilename('fullpath'));
    allPaperBaselines = {'PGA', 'GA', 'PSO', 'DE', 'GWO', 'VO', 'TOC', 'SAO', 'RIME'};

    if nargin < 1 || isempty(requestedAlgs)
        requested = allPaperBaselines;
    else
        requested = cellstr(requestedAlgs);
    end
    if nargin < 2 || isempty(externalDir)
        externalDir = fullfile(thisDir, 'external');
    else
        externalDir = char(externalDir);
    end

    rootDir = fileparts(fileparts(thisDir));
    dirExists = isfolder(externalDir);
    if dirExists
        addpath(externalDir, '-begin');
        % Ensure repository core ALDPGA.m and initialization.m can never be shadowed
        addpath(fullfile(rootDir, 'algorithms'), '-begin');
    end

    available = {};
    missing = {};
    shadowed = {};
    resolvedPaths = struct();

    for k = 1:numel(requested)
        alg = requested{k};
        expectedFile = fullfile(externalDir, [alg '.m']);
        if dirExists && isfile(expectedFile)
            available{end+1} = alg; %#ok<AGROW>
            allMatches = which(alg, '-all');
            if isempty(allMatches)
                resolvedPaths.(alg) = expectedFile;
            else
                resolvedPaths.(alg) = allMatches{1};
                if numel(allMatches) > 1 || ~strcmpi(allMatches{1}, expectedFile)
                    shadowed{end+1} = sprintf('%s -> %s (%d matches)', ...
                        alg, allMatches{1}, numel(allMatches)); %#ok<AGROW>
                end
            end
        else
            missing{end+1} = alg; %#ok<AGROW>
            resolvedPaths.(alg) = '';
        end
    end

    if isempty(available)
        modeRec = 'standalone';
    elseif numel(available) == numel(allPaperBaselines) && isempty(setdiff(allPaperBaselines, available))
        modeRec = 'full_comparison';
    else
        modeRec = 'partial_comparison';
    end

    reg = struct( ...
        'externalDir', externalDir, ...
        'externalDirExists', dirExists, ...
        'requested', {requested}, ...
        'available', {available}, ...
        'missing', {missing}, ...
        'shadowed', {shadowed}, ...
        'resolvedPaths', resolvedPaths, ...
        'modeRecommendation', modeRec);
end
