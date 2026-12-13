function [latexLines, winCounts] = export_latex_table(meanCsvPath, stdCsvPath, outTexPath)
% EXPORT_LATEX_TABLE  Export benchmark mean/std summary CSVs to LaTeX rows.
%
%   [latexLines, winCounts] = EXPORT_LATEX_TABLE(meanCsvPath, stdCsvPath, outTexPath)
%   reads mean and standard deviation summary CSVs, aligns functions by
%   Func ID, highlights the lowest-mean algorithm(s) per function with
%   \cellcolor{lightblue}, appends a first-place count row, and optionally
%   writes UTF-8 LaTeX rows to outTexPath.

    if ~isfile(meanCsvPath)
        error('ALDPGA:MissingInputCSV', 'Mean CSV not found: %s', meanCsvPath);
    end
    if ~isfile(stdCsvPath)
        error('ALDPGA:MissingInputCSV', 'Std CSV not found: %s', stdCsvPath);
    end

    tMean = readtable(meanCsvPath, 'TextType', 'string');
    tStd = readtable(stdCsvPath, 'TextType', 'string');

    funcMean = string(tMean.Func);
    [ok, idx] = ismember(funcMean, string(tStd.Func));
    if ~all(ok) || numel(unique(funcMean)) ~= numel(funcMean)
        error('ALDPGA:FunctionMismatch', 'Func IDs differ between mean and std CSVs.');
    end
    tStd = tStd(idx, :);

    algCols = setdiff(tMean.Properties.VariableNames, {'Func'}, 'stable');
    if ~isequal(algCols, setdiff(tStd.Properties.VariableNames, {'Func'}, 'stable'))
        error('ALDPGA:ColumnMismatch', 'Algorithm columns differ between mean and std CSVs.');
    end

    nFuncs = height(tMean);
    nAlgs = numel(algCols);
    meanMat = zeros(nFuncs, nAlgs);
    stdMat = zeros(nFuncs, nAlgs);
    for j = 1:nAlgs
        meanMat(:, j) = double(tMean.(algCols{j}));
        stdMat(:, j) = double(tStd.(algCols{j}));
    end

    winCounts = zeros(1, nAlgs);
    latexLines = strings(2 * nFuncs + 1, 1);
    lineIdx = 0;

    for i = 1:nFuncs
        rowMin = min(meanMat(i, :));
        isBest = abs(meanMat(i, :) - rowMin) <= 1e-12 * max(1, abs(rowMin));
        winCounts = winCounts + double(isBest);

        meanCells = strings(1, nAlgs);
        stdCells = strings(1, nAlgs);
        for j = 1:nAlgs
            mStr = sprintf('%.3e', meanMat(i, j));
            sStr = sprintf('%.3e', stdMat(i, j));
            if isBest(j)
                meanCells(j) = sprintf('\\cellcolor{lightblue}\\textbf{%s}', mStr);
                stdCells(j) = sprintf('\\cellcolor{lightblue}\\textbf{%s}', sStr);
            else
                meanCells(j) = string(mStr);
                stdCells(j) = string(sStr);
            end
        end

        lineIdx = lineIdx + 1;
        latexLines(lineIdx) = sprintf('\\multirow{2}{*}{%s} & Mean & %s \\\\', ...
            funcMean(i), strjoin(meanCells, ' & '));
        lineIdx = lineIdx + 1;
        latexLines(lineIdx) = sprintf(' & Std & %s \\\\ \\hline', ...
            strjoin(stdCells, ' & '));
    end

    countCells = compose('%d', winCounts);
    latexLines(end) = sprintf('Best count & -- & %s \\\\', strjoin(countCells, ' & '));

    if nargin >= 3 && ~isempty(outTexPath)
        outFolder = fileparts(char(outTexPath));
        if ~isempty(outFolder) && ~isfolder(outFolder)
            mkdir(outFolder);
        end
        fid = fopen(char(outTexPath), 'w', 'n', 'UTF-8');
        if fid == -1
            error('ALDPGA:WriteFailed', 'Cannot write LaTeX file: %s', char(outTexPath));
        end
        cleanupFid = onCleanup(@() fclose(fid)); %#ok<NASGU>
        for k = 1:numel(latexLines)
            fprintf(fid, '%s\n', latexLines(k));
        end
    end
end
