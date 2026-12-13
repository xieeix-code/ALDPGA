function res = run_order_of_magnitude(inputSource, baselines, outDir)
% RUN_ORDER_OF_MAGNITUDE  Compare ALDPGA against baseline algorithms by
%   order-of-magnitude symbols (++/+/--/-) directly from summary CSVs.
%
%   res = RUN_ORDER_OF_MAGNITUDE() evaluates 'cec2017_100d' against all 9
%   baselines using results/summary/cec/cec2017_100d_{best,mean,std}.csv
%   and writes CSVs to outputs/statistics/order_of_magnitude/.
%
%   res = RUN_ORDER_OF_MAGNITUDE(inputSource, baselines, outDir) accepts:
%     inputSource - Benchmark prefix string (e.g. 'cec2017_100d',
%                   'cec2017_50d', 'cec2020_50d', 'cec2020_100d',
%                   'cec2022_20d') OR a struct with fields:
%                   name, bestTable, meanTable, stdTable (for unit tests).
%     baselines   - Baseline name or cell/string array (default: 9 baselines).
%     outDir      - Output folder path (pass '' to skip writing files).
%
%   Symbol rules (minimization, ALDPGA vs baseline):
%     - Both values > 0: diffOrder = log10(valAldpga) - log10(valBase)
%         diffOrder <= -1 : ALDPGA "++", baseline "--" (at least 10x smaller)
%         diffOrder >=  1 : ALDPGA "--", baseline "++" (at least 10x larger)
%         otherwise       : valAldpga <= valBase -> "+", "-"; else "-", "+"
%     - Zero or non-positive fallback (avoids log10(0) = -Inf):
%         valAldpga == valBase               -> "+", "-" (exact tie recorded)
%         valAldpga == 0 && valBase > 0      -> "++", "--"
%         valBase == 0 && valAldpga > 0      -> "--", "++"
%         otherwise                          -> sign(valBase - valAldpga)

    thisDir = fileparts(mfilename('fullpath'));
    rootDir = fileparts(fileparts(fileparts(thisDir)));

    if nargin < 1 || isempty(inputSource)
        inputSource = 'cec2017_100d';
    end
    if nargin < 2 || isempty(baselines)
        baselines = {'GWO', 'TOC', 'PSO', 'GA', 'DE', 'RIME', 'SAO', 'VO', 'PGA'};
    elseif ischar(baselines) || isstring(baselines)
        baselines = cellstr(baselines);
    end
    if nargin < 3
        outDir = fullfile(rootDir, 'outputs', 'statistics', 'order_of_magnitude');
    end

    if isstruct(inputSource)
        prefix = char(inputSource.name);
        tBest = inputSource.bestTable;
        tMean = inputSource.meanTable;
        tStd = inputSource.stdTable;
    else
        prefix = char(inputSource);
        cecDir = fullfile(rootDir, 'results', 'summary', 'cec');
        tBest = readtable(fullfile(cecDir, [prefix '_best.csv']), 'TextType', 'string');
        tMean = readtable(fullfile(cecDir, [prefix '_mean.csv']), 'TextType', 'string');
        tStd = readtable(fullfile(cecDir, [prefix '_std.csv']), 'TextType', 'string');
    end

    % Align functions strictly by Func ID across best, mean, and std tables
    funcBest = string(tBest.Func);
    [okMean, idxMean] = ismember(funcBest, string(tMean.Func));
    [okStd, idxStd] = ismember(funcBest, string(tStd.Func));
    if ~all(okMean) || ~all(okStd) || numel(unique(funcBest)) ~= numel(funcBest)
        error('ALDPGA:FunctionMismatch', ...
            'Function IDs must be unique and identical across best/mean/std tables.');
    end
    tMean = tMean(idxMean, :);
    tStd = tStd(idxStd, :);

    target = 'ALDPGA';
    nBase = numel(baselines);
    detailTables = struct();

    Baseline = strings(nBase, 1);
    Best_Summary = strings(nBase, 1);
    Mean_Summary = strings(nBase, 1);
    Std_Summary = strings(nBase, 1);
    Best_PP = zeros(nBase, 1); Best_P = zeros(nBase, 1); Best_MM = zeros(nBase, 1); Best_M = zeros(nBase, 1);
    Mean_PP = zeros(nBase, 1); Mean_P = zeros(nBase, 1); Mean_MM = zeros(nBase, 1); Mean_M = zeros(nBase, 1);
    Std_PP = zeros(nBase, 1);  Std_P = zeros(nBase, 1);  Std_MM = zeros(nBase, 1);  Std_M = zeros(nBase, 1);
    ExactTies = zeros(nBase, 1);
    NonPositiveFallbacks = zeros(nBase, 1);

    for k = 1:nBase
        base = baselines{k};
        Baseline(k) = string(base);

        [aBest, bBest, cBest] = classifyVectors(double(tBest.(target)), double(tBest.(base)));
        [aMean, bMean, cMean] = classifyVectors(double(tMean.(target)), double(tMean.(base)));
        [aStd,  bStd,  cStd]  = classifyVectors(double(tStd.(target)),  double(tStd.(base)));

        Best_Summary(k) = cBest.aldpgaSummary;
        Mean_Summary(k) = cMean.aldpgaSummary;
        Std_Summary(k) = cStd.aldpgaSummary;

        Best_PP(k) = cBest.pp; Best_P(k) = cBest.p; Best_MM(k) = cBest.mm; Best_M(k) = cBest.m;
        Mean_PP(k) = cMean.pp; Mean_P(k) = cMean.p; Mean_MM(k) = cMean.mm; Mean_M(k) = cMean.m;
        Std_PP(k) = cStd.pp;   Std_P(k) = cStd.p;   Std_MM(k) = cStd.mm;   Std_M(k) = cStd.m;

        ExactTies(k) = cBest.exactTies + cMean.exactTies + cStd.exactTies;
        NonPositiveFallbacks(k) = cBest.nonPosFallbacks + cMean.nonPosFallbacks + cStd.nonPosFallbacks;

        funcCol = [funcBest; "++/+/--/-"];
        detailTbl = table( ...
            funcCol, ...
            [double(tBest.(base)); NaN], [bBest; cBest.baseSummary], ...
            [double(tMean.(base)); NaN], [bMean; cMean.baseSummary], ...
            [double(tStd.(base));  NaN], [bStd;  cStd.baseSummary], ...
            [double(tBest.(target)); NaN], [aBest; cBest.aldpgaSummary], ...
            [double(tMean.(target)); NaN], [aMean; cMean.aldpgaSummary], ...
            [double(tStd.(target));  NaN], [aStd;  cStd.aldpgaSummary], ...
            'VariableNames', { ...
            'Func', ...
            [base '_best'], [base '_best_sym'], ...
            [base '_mean'], [base '_mean_sym'], ...
            [base '_std'],  [base '_std_sym'], ...
            'ALDPGA_best', 'ALDPGA_best_sym', ...
            'ALDPGA_mean', 'ALDPGA_mean_sym', ...
            'ALDPGA_std',  'ALDPGA_std_sym'});

        detailTables.(base) = detailTbl;
    end

    summaryTable = table(Baseline, Best_Summary, Mean_Summary, Std_Summary, ...
        Best_PP, Best_P, Best_MM, Best_M, ...
        Mean_PP, Mean_P, Mean_MM, Mean_M, ...
        Std_PP, Std_P, Std_MM, Std_M, ...
        ExactTies, NonPositiveFallbacks);

    if ~isempty(outDir)
        if ~isfolder(outDir)
            mkdir(outDir);
        end
        writetable(summaryTable, fullfile(outDir, ['order_of_magnitude_' prefix '.csv']));
        for k = 1:nBase
            base = baselines{k};
            writetable(detailTables.(base), fullfile(outDir, ['detail_' prefix '_ALDPGA_vs_' base '.csv']));
        end
    end

    res = struct( ...
        'benchmark', prefix, ...
        'numFunctions', numel(funcBest), ...
        'summary', summaryTable, ...
        'details', detailTables, ...
        'outDir', outDir);
end

function [aSym, bSym, counts] = classifyVectors(vAldpga, vBase)
% CLASSIFYVECTORS  Assign ++/+/--/- order-of-magnitude comparison symbols.
    n = numel(vAldpga);
    aSym = strings(n, 1);
    bSym = strings(n, 1);
    exactTies = 0;
    nonPosFallbacks = 0;

    for i = 1:n
        va = vAldpga(i);
        vb = vBase(i);
        if ~isfinite(va) || ~isfinite(vb)
            error('ALDPGA:NonFiniteValues', 'Non-finite input at row %d.', i);
        end

        if va == vb
            exactTies = exactTies + 1;
        end

        if va > 0 && vb > 0
            diffOrder = log10(va) - log10(vb);
            if diffOrder <= -1
                aSym(i) = "++"; bSym(i) = "--";
            elseif diffOrder >= 1
                aSym(i) = "--"; bSym(i) = "++";
            elseif va <= vb
                aSym(i) = "+";  bSym(i) = "-";
            else
                aSym(i) = "-";  bSym(i) = "+";
            end
        else
            nonPosFallbacks = nonPosFallbacks + 1;
            if va == vb
                aSym(i) = "+";  bSym(i) = "-";
            elseif va == 0 && vb > 0
                aSym(i) = "++"; bSym(i) = "--";
            elseif vb == 0 && va > 0
                aSym(i) = "--"; bSym(i) = "++";
            elseif va < vb
                aSym(i) = "+";  bSym(i) = "-";
            else
                aSym(i) = "-";  bSym(i) = "+";
            end
        end
    end

    pp = sum(aSym == "++");
    p  = sum(aSym == "+");
    mm = sum(aSym == "--");
    m  = sum(aSym == "-");

    bpp = sum(bSym == "++");
    bp  = sum(bSym == "+");
    bmm = sum(bSym == "--");
    bm  = sum(bSym == "-");

    counts = struct( ...
        'pp', pp, 'p', p, 'mm', mm, 'm', m, ...
        'aldpgaSummary', string(sprintf('%d/%d/%d/%d', pp, p, mm, m)), ...
        'baseSummary', string(sprintf('%d/%d/%d/%d', bpp, bp, bmm, bm)), ...
        'exactTies', exactTies, ...
        'nonPosFallbacks', nonPosFallbacks);
end
