function fig = plot_boxplot(yearLabel, dim, funcNum, runMatrix, algNames, varargin)
% PLOT_BOXPLOT  Plot per-run fitness boxplots across competing algorithms.
%
%   fig = PLOT_BOXPLOT(yearLabel, dim, funcNum, runMatrix, algNames, ...)
%   creates a formatted boxplot comparing multiple algorithms on a single
%   benchmark function.
%
%   Note: Per-run values (runMatrix, numRuns-by-numAlgs) are produced by
%   full experiment runs or archived MAT workspaces; summary CSV tables in
%   results/summary/ contain aggregated statistics only.
%
%   Inputs:
%     yearLabel - Benchmark label string, e.g. 'CEC2017', 'CEC2020', 'CEC2022'.
%     dim       - Problem dimensionality (positive integer).
%     funcNum   - Benchmark function index (positive integer).
%     runMatrix - numRuns-by-numAlgs matrix of final run fitness values.
%     algNames  - Cell/string array of algorithm names (length numAlgs).
%
%   Name-Value Options:
%     'Visible'  - 'on' (default) or 'off'.
%     'SavePath' - Optional file path to save the figure (PNG/PDF/FIG).
%
%   Dependencies:
%     - Statistics and Machine Learning Toolbox (boxplot).

    p = inputParser;
    addParameter(p, 'Visible', 'on', @(v) ischar(v) || isstring(v));
    addParameter(p, 'SavePath', '', @(v) ischar(v) || isstring(v));
    parse(p, varargin{:});

    if nargin < 5 || isempty(algNames)
        algNames = {'GWO', 'TOC', 'PSO', 'GA', 'DE', 'RIME', 'SAO', 'VO', 'PGA', 'ALDPGA'};
    else
        algNames = cellstr(algNames);
    end

    if size(runMatrix, 2) ~= numel(algNames)
        error('ALDPGA:DimensionMismatch', ...
            'runMatrix column count (%d) must match algNames length (%d).', ...
            size(runMatrix, 2), numel(algNames));
    end

    displayLabels = algNames;
    aldpgaIdx = strcmp(algNames, 'ALDPGA');
    displayLabels(aldpgaIdx) = {'\bf ALDPGA'};

    fig = figure('Visible', char(p.Results.Visible), 'Color', 'w');
    ax = axes(fig);
    boxplot(ax, runMatrix, 'Labels', displayLabels, 'Symbol', 'o', ...
        'OutlierSize', 3, 'Widths', 0.55);

    set(ax, 'TickLabelInterpreter', 'tex', 'FontSize', 9, 'Box', 'on');
    xtickangle(ax, 30);
    title(ax, sprintf('%s: F%d (%dD)', char(yearLabel), funcNum, dim), 'FontSize', 10);
    ylabel(ax, 'Best Fitness', 'FontSize', 10);
    grid(ax, 'on');

    savePath = char(p.Results.SavePath);
    if ~isempty(savePath)
        outFolder = fileparts(savePath);
        if ~isempty(outFolder) && ~isfolder(outFolder)
            mkdir(outFolder);
        end
        exportgraphics(fig, savePath, 'Resolution', 300);
    end
end
