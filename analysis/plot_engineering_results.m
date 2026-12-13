function fig = plot_engineering_results(problemTitle, curves, algNames, varargin)
% PLOT_ENGINEERING_RESULTS  Plot convergence curves for an engineering
%   optimization problem with distinct colors and line styles per algorithm.
%
%   fig = PLOT_ENGINEERING_RESULTS(problemTitle, curves, algNames, ...)
%   plots each row of curves (numAlgs-by-T) against iteration index 1..T.
%
%   Note: Per-iteration convergence trajectories require full experiment
%   runs or archived MAT workspaces; summary CSV tables in results/summary/
%   contain final aggregated statistics only.
%
%   Inputs:
%     problemTitle - English problem title (e.g. 'Tension/Compression Spring').
%     curves       - numAlgs-by-T numeric matrix of convergence curves.
%     algNames     - Cell/string array of algorithm names (length numAlgs).
%
%   Name-Value Options:
%     'Visible'  - 'on' (default) or 'off'.
%     'LogScale' - Logical flag for log-scale y-axis (default: true).
%     'SavePath' - Optional file path to save the figure (PNG/PDF).

    p = inputParser;
    addParameter(p, 'Visible', 'on', @(v) ischar(v) || isstring(v));
    addParameter(p, 'LogScale', true, @islogical);
    addParameter(p, 'SavePath', '', @(v) ischar(v) || isstring(v));
    parse(p, varargin{:});

    if nargin < 3 || isempty(algNames)
        algNames = {'GWO', 'TOC', 'PSO', 'GA', 'DE', 'RIME', 'SAO', 'VO', 'PGA', 'ALDPGA'};
    else
        algNames = cellstr(algNames);
    end

    numAlgs = size(curves, 1);
    if numAlgs ~= numel(algNames)
        error('ALDPGA:DimensionMismatch', ...
            'curves row count (%d) must match algNames length (%d).', ...
            numAlgs, numel(algNames));
    end

    % Distinct palette reserving vivid red strictly for ALDPGA
    basePalette = [
        0.0000, 0.4470, 0.7410;  % blue
        0.9290, 0.6940, 0.1250;  % gold
        0.4940, 0.1840, 0.5560;  % purple
        0.4660, 0.6740, 0.1880;  % green
        0.3010, 0.7450, 0.9330;  % cyan
        0.6350, 0.0780, 0.1840;  % burgundy
        0.4500, 0.4500, 0.4500;  % gray
        0.8500, 0.3250, 0.0980;  % orange (distinct from ALDPGA red)
        0.0000, 0.2500, 0.6000;  % navy (PGA)
    ];
    baseStyles = {'-', '--', '-.', ':', '-', '--', '-.', ':', '--'};
    aldpgaColor = [0.9000, 0.0500, 0.0500];

    fig = figure('Visible', char(p.Results.Visible), 'Color', 'w');
    ax = axes(fig);
    hold(ax, 'on');

    iters = 1:size(curves, 2);
    baseIdx = 0;
    for k = 1:numAlgs
        isAldpga = strcmp(algNames{k}, 'ALDPGA');
        if isAldpga
            c = aldpgaColor;
            ls = '-';
            lw = 2.2;
        else
            baseIdx = baseIdx + 1;
            pIdx = mod(baseIdx - 1, size(basePalette, 1)) + 1;
            sIdx = mod(baseIdx - 1, numel(baseStyles)) + 1;
            c = basePalette(pIdx, :);
            ls = baseStyles{sIdx};
            lw = 1.3;
        end
        plot(ax, iters, curves(k, :), 'Color', c, 'LineStyle', ls, ...
            'LineWidth', lw, 'DisplayName', algNames{k});
    end

    if p.Results.LogScale && all(curves(:) > 0)
        set(ax, 'YScale', 'log');
    end

    hold(ax, 'off');
    grid(ax, 'on');
    box(ax, 'on');
    xlabel(ax, 'Iteration', 'FontSize', 10);
    ylabel(ax, 'Best Fitness', 'FontSize', 10);
    title(ax, char(problemTitle), 'FontSize', 11);
    legend(ax, 'Location', 'northeast', 'NumColumns', 2);

    savePath = char(p.Results.SavePath);
    if ~isempty(savePath)
        outFolder = fileparts(savePath);
        if ~isempty(outFolder) && ~isfolder(outFolder)
            mkdir(outFolder);
        end
        exportgraphics(fig, savePath, 'Resolution', 300);
    end
end
