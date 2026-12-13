function [lb, ub, dim, fobj, info] = engineering_problems(problemId, penaltyConfig)
% ENGINEERING_PROBLEMS  Unified 8-problem engineering optimization interface.
%
%   [lb, ub, dim, fobj, info] = ENGINEERING_PROBLEMS(problemId)
%   [lb, ub, dim, fobj, info] = ENGINEERING_PROBLEMS(problemId, penaltyConfig)
%
%   Paper problems (Symmetry 2026, 18(1), 64; default set in run_engineering):
%     1 - Tension/compression spring design (dim=3; default penalty 1e6)
%     3 - Three-bar truss design (dim=2; supports 'archive_1e101' [default]
%         and 'unified_1e6')
%     8 - Cantilever beam design (dim=5; default penalty 1e6)
%
%   Extended problems (require explicit selection):
%     2 - Pressure vessel design (dim=4)
%     4 - Welded beam design (dim=4)
%     5 - Speed reducer design (dim=7)
%     6 - Gear train design (dim=4, unconstrained)
%     7 - Rolling element bearing design (dim=10)
%
%   Outputs:
%     lb, ub - 1-by-dim lower and upper bound row vectors.
%     dim    - Problem dimensionality.
%     fobj   - Penalized objective handle @(x) returning scalar fitness.
%     info   - Metadata struct including id, key, title, isPaperProblem,
%              numConstraints, penaltyFactor, penaltyConfig, penaltySource,
%              and evalDetail handle @(x) -> [f, g, penalty, fitness].
%
%   Notes:
%     - Constraint inequalities follow g(x) <= 0 for feasibility.
%     - Exact archived expression ordering is preserved (notably
%       sqrt(2)*x1^2 in three-bar truss) with no tolerance tampering.

    if nargin < 2 || isempty(penaltyConfig)
        penaltyConfig = 'default';
    else
        penaltyConfig = lower(char(penaltyConfig));
    end

    id = resolveProblemId(problemId);

    switch id
        case 1
            key = 'tension_compression_spring';
            titleStr = 'Tension/Compression Spring Design';
            isPaper = true;
            lb = [0.05, 0.25, 2];
            ub = [2, 1.3, 15];
            numCon = 4;
            switch penaltyConfig
                case {'default', 'paper', 'paper_1e6', 'unified_1e6'}
                    pf = 1e6;
                    cfgName = 'paper_1e6';
                    cfgSource = 'Archived Oldest/Engineering_Problems.m and Engineering_Problems_8.m (matches 300/300 archived runs)';
                case {'legacy_1e3', '1e3'}
                    pf = 1e3;
                    cfgName = 'legacy_1e3';
                    cfgSource = 'Archived 2_ResultProcessing/Engineering_Problems.m historical variant (matches 132/300 archived runs)';
                otherwise
                    error('ALDPGA:InvalidPenaltyConfig', ...
                        'Unsupported penaltyConfig "%s" for problem 1.', penaltyConfig);
            end
            evalDetail = @(x) evalSpring(x, pf);

        case 2
            key = 'pressure_vessel';
            titleStr = 'Pressure Vessel Design';
            isPaper = false;
            lb = [0.0625, 0.0625, 10, 10];
            ub = [6.1875, 6.1875, 200, 200];
            numCon = 4;
            switch penaltyConfig
                case {'default', 'unified_1e6', '1e6'}
                    pf = 1e6;
                    cfgName = 'unified_1e6';
                    cfgSource = 'Archived Engineering_Problems_8.m';
                case {'archive_1e101', '1e101', '10e100'}
                    pf = 10e100;
                    cfgName = 'archive_1e101';
                    cfgSource = 'Archived Engineering_Problems.m (10e100)';
                otherwise
                    error('ALDPGA:InvalidPenaltyConfig', ...
                        'Unsupported penaltyConfig "%s" for problem 2.', penaltyConfig);
            end
            evalDetail = @(x) evalPressureVessel(x, pf);

        case 3
            key = 'three_bar_truss';
            titleStr = 'Three-Bar Truss Design';
            isPaper = true;
            lb = [1e-4, 1e-4];
            ub = [1, 1];
            numCon = 3;
            switch penaltyConfig
                case {'default', 'archive_1e101', '1e101', '10e100'}
                    pf = 10e100;
                    cfgName = 'archive_1e101';
                    cfgSource = 'Archived Engineering_Problems.m (10e100; MAT handle target, indistinguishable from 1e6 on 300 feasible final solutions)';
                case {'unified_1e6', '1e6'}
                    pf = 1e6;
                    cfgName = 'unified_1e6';
                    cfgSource = 'Archived Engineering_Problems_8.m (1e6; alternative config, indistinguishable from 10e100 on 300 feasible final solutions)';
                otherwise
                    error('ALDPGA:InvalidPenaltyConfig', ...
                        'Unsupported penaltyConfig "%s" for problem 3.', penaltyConfig);
            end
            evalDetail = @(x) evalThreeBar(x, pf);

        case 4
            key = 'welded_beam';
            titleStr = 'Welded Beam Design';
            isPaper = false;
            lb = [0.1, 0.1, 0.1, 0.1];
            ub = [2, 10, 10, 2];
            numCon = 7;
            switch penaltyConfig
                case {'default', 'unified_1e6', '1e6'}
                    pf = 1e6;
                    cfgName = 'unified_1e6';
                    cfgSource = 'Archived Engineering_Problems_8.m';
                case {'archive_1e101', '1e101', '10e100'}
                    pf = 10e100;
                    cfgName = 'archive_1e101';
                    cfgSource = 'Archived Engineering_Problems.m (10e100)';
                otherwise
                    error('ALDPGA:InvalidPenaltyConfig', ...
                        'Unsupported penaltyConfig "%s" for problem 4.', penaltyConfig);
            end
            evalDetail = @(x) evalWeldedBeam(x, pf);

        case 5
            key = 'speed_reducer';
            titleStr = 'Speed Reducer Design';
            isPaper = false;
            lb = [2.6, 0.7, 17, 7.3, 7.3, 2.9, 5];
            ub = [3.6, 0.8, 28, 8.3, 8.3, 3.9, 5.5];
            numCon = 11;
            pf = resolveUnifiedPenalty(penaltyConfig, id);
            cfgName = 'unified_1e6';
            cfgSource = 'Archived Engineering_Problems_8.m';
            evalDetail = @(x) evalSpeedReducer(x, pf);

        case 6
            key = 'gear_train';
            titleStr = 'Gear Train Design';
            isPaper = false;
            lb = [12, 12, 12, 12];
            ub = [60, 60, 60, 60];
            numCon = 0;
            pf = 0;
            cfgName = 'unconstrained';
            cfgSource = 'Archived Engineering_Problems_8.m (unconstrained, integer-rounded variables)';
            evalDetail = @(x) evalGearTrain(x);

        case 7
            key = 'rolling_element_bearing';
            titleStr = 'Rolling Element Bearing Design';
            isPaper = false;
            D = 160;
            d = 90;
            lb = [0.5*(D+d), 0.15*(D-d), 4, 0.515, 0.515, 0.4, 0.6, 0.3, 0.02, 0.6];
            ub = [0.6*(D+d), 0.45*(D-d), 50, 0.6, 0.6, 0.5, 0.7, 0.4, 0.1, 0.85];
            numCon = 9;
            pf = resolveUnifiedPenalty(penaltyConfig, id);
            cfgName = 'unified_1e6';
            cfgSource = 'Archived Engineering_Problems_8.m';
            evalDetail = @(x) evalRollingBearing(x, pf);

        case 8
            key = 'cantilever_beam';
            titleStr = 'Cantilever Beam Design';
            isPaper = true;
            lb = [0.01, 0.01, 0.01, 0.01, 0.01];
            ub = [100, 100, 100, 100, 100];
            numCon = 1;
            pf = resolveUnifiedPenalty(penaltyConfig, id);
            cfgName = 'paper_1e6';
            cfgSource = 'Archived Engineering_Problems_8.m>cantilever_beam (matches 300/300 archived runs)';
            evalDetail = @(x) evalCantileverBeam(x, pf);
    end

    dim = numel(lb);
    fobj = @(x) extractFitness(evalDetail, x);

    info = struct( ...
        'id', id, ...
        'key', key, ...
        'title', titleStr, ...
        'isPaperProblem', isPaper, ...
        'dim', dim, ...
        'lb', lb, ...
        'ub', ub, ...
        'numConstraints', numCon, ...
        'penaltyFactor', pf, ...
        'penaltyConfig', cfgName, ...
        'penaltySource', cfgSource, ...
        'evalDetail', evalDetail);
end

function id = resolveProblemId(problemId)
    if isnumeric(problemId) && isscalar(problemId) && ismember(problemId, 1:8)
        id = double(problemId);
        return;
    end
    if ischar(problemId) || isstring(problemId)
        name = lower(strtrim(char(problemId)));
        switch name
            case {'1', 'spring', 'tension_compression_spring'}
                id = 1;
            case {'2', 'pvd', 'pressure_vessel'}
                id = 2;
            case {'3', 'three_bar', 'three_bar_truss'}
                id = 3;
            case {'4', 'welded_beam'}
                id = 4;
            case {'5', 'speed_reducer'}
                id = 5;
            case {'6', 'gear_train'}
                id = 6;
            case {'7', 'rolling_element_bearing'}
                id = 7;
            case {'8', 'cantilever', 'cantilever_beam'}
                id = 8;
            otherwise
                error('ALDPGA:UnknownProblem', 'Unknown engineering problem: %s', name);
        end
        return;
    end
    error('ALDPGA:UnknownProblem', 'problemId must be an integer in 1..8 or a valid problem key.');
end

function pf = resolveUnifiedPenalty(penaltyConfig, id)
    switch penaltyConfig
        case {'default', 'paper', 'paper_1e6', 'unified_1e6', '1e6'}
            pf = 1e6;
        otherwise
            error('ALDPGA:InvalidPenaltyConfig', ...
                'Unsupported penaltyConfig "%s" for problem %d.', penaltyConfig, id);
    end
end

function fitness = extractFitness(evalDetail, x)
    [~, ~, ~, fitness] = evalDetail(x);
end

function validateDim(x, expectedDim, name)
    if ~isnumeric(x) || numel(x) ~= expectedDim
        error('ALDPGA:InvalidVectorLength', ...
            '%s expects a %d-element vector, got %d.', name, expectedDim, numel(x));
    end
end

function [f, g, penalty, fitness] = evalSpring(x, pf)
    validateDim(x, 3, 'spring');
    x1 = x(1); x2 = x(2); x3 = x(3);
    f = (x3+2)*x2*(x1^2);
    g1 = 1-((x2^3)*x3)/(71785*(x1^4));
    g2 = (4*(x2^2)-x1*x2)/(12566*(x2*(x1^3)-(x1^4))) + 1/(5108*(x1^2))-1;
    g3 = 1-(140.45*x1)/((x2^2)*x3);
    g4 = ((x1+x2)/1.5)-1;
    g = [g1, g2, g3, g4];
    p1 = pf*(max(0,g1))^2;
    p2 = pf*(max(0,g2))^2;
    p3 = pf*(max(0,g3))^2;
    p4 = pf*(max(0,g4))^2;
    penalty = p1 + p2 + p3 + p4;
    fitness = f + penalty;
end

function [f, g, penalty, fitness] = evalPressureVessel(x, pf)
    validateDim(x, 4, 'pressure_vessel');
    x1 = x(1); x2 = x(2); x3 = x(3); x4 = x(4);
    f = 0.6224*x1*x3*x4 + 1.7781*x2*x3^2 + 3.1661*x1^2*x4 + 19.84*x1^2*x3;
    g1 = -x1 + 0.0193*x3;
    g2 = -x2 + 0.00954*x3;
    g3 = -pi*x3^2*x4 - (4/3)*pi*x3^3 + 1296000;
    g4 = x4 - 240;
    g = [g1, g2, g3, g4];
    p1 = pf*(max(0,g1))^2;
    p2 = pf*(max(0,g2))^2;
    p3 = pf*(max(0,g3))^2;
    p4 = pf*(max(0,g4))^2;
    penalty = p1 + p2 + p3 + p4;
    fitness = f + penalty;
end

function [f, g, penalty, fitness] = evalThreeBar(x, pf)
    validateDim(x, 2, 'three_bar_truss');
    l = 100; P = 2; q = 2;
    x1 = x(1); x2 = x(2);
    f = l*(2*sqrt(2)*x1+x2);
    % Preserve archived sqrt(2)*x1^2 evaluation order exactly
    g1 = P*(sqrt(2)*x1+x2)/(sqrt(2)*x1^2+2*x1*x2)-q;
    g2 = P*(x2)/(sqrt(2)*x1^2+2*x1*x2)-q;
    g3 = P/(sqrt(2)*x2+x1)-q;
    g = [g1, g2, g3];
    p1 = pf*(max(0,g1))^2;
    p2 = pf*(max(0,g2))^2;
    p3 = pf*(max(0,g3))^2;
    penalty = p1 + p2 + p3;
    fitness = f + penalty;
end

function [f, g, penalty, fitness] = evalWeldedBeam(x, pf)
    validateDim(x, 4, 'welded_beam');
    P = 6000; L = 14; E = 30e6; G = 12e6;
    tmax = 13600; sigma_max = 30000; deta_max = 0.25;
    x1 = x(1); x2 = x(2); x3 = x(3); x4 = x(4);
    M = P*(L+0.5*x2);
    r1 = (x2^2)/4;
    r2 = ((x1+x3)/2)^2;
    R = (r1+r2)^0.5;
    j1 = sqrt(2)*x1*x2;
    j2 = (x2^2)/12;
    j3 = ((x1+x3)/2)^2;
    J = 2*(j1*(j2+j3));
    sigma_x = 6*P*L/(x4*x3^2);
    deta_x = 4*P*L^3/((E*x4)*(x3^3));
    p1 = (4.013*E*((x3^2)*(x4^6)/36)^0.5)/(L^2);
    p2 = (x3/(2*L))*(E/(4*G))^0.5;
    Pc = p1*(1-p2);
    % Matches archived Engineering_Problems.m / Engineering_Problems_8.m verbatim
    t_1 = P/(sqrt(2*x1*x2));
    t_2 = M*R/J;
    t = ((t_1)^2 + 2*t_1*t_2*(x2/(2*R))+(t_2)^2)^0.5;
    f = 1.10471*(x1^2)*x2 + 0.04811*x3*x4*(14+x2);
    g1 = t - tmax;
    g2 = sigma_x - sigma_max;
    g3 = deta_x - deta_max;
    g4 = x1 - x4;
    g5 = P - Pc;
    g6 = 0.125 - x1;
    g7 = 1.10471*(x1^2)*x2 + 0.04811*x3*x4*(14+x2) - 5;
    g = [g1, g2, g3, g4, g5, g6, g7];
    penalty = pf*(max(0,g1))^2 + pf*(max(0,g2))^2 + pf*(max(0,g3))^2 + ...
              pf*(max(0,g4))^2 + pf*(max(0,g5))^2 + pf*(max(0,g6))^2 + ...
              pf*(max(0,g7))^2;
    fitness = f + penalty;
end

function [f, g, penalty, fitness] = evalSpeedReducer(x, pf)
    validateDim(x, 7, 'speed_reducer');
    x1 = x(1); x2 = x(2); x3 = x(3); x4 = x(4);
    x5 = x(5); x6 = x(6); x7 = x(7);
    f = 0.7854*x1*x2^2*(3.3333*x3^2 + 14.9334*x3 - 43.0934) - ...
        1.508*x1*(x6^2 + x7^2) + 7.4777*(x6^3+x7^3) + 0.7854*(x4*x6^2 + x5*x7^2);
    g1  = (27/(x1*x2^2*x3)) - 1;
    g2  = (397.5/(x1*x2^2*x3^2)) - 1;
    g3  = (1.93*x4^3/(x2*x3*x6^4)) - 1;
    g4  = (1.93*x5^3/(x2*x3*x7^4)) - 1;
    g5  = (1/(110*x6^3))*(((745*x4/(x2*x3))^2 + 16.9*1e6)^0.5) - 1;
    g6  = (1/(85*x7^3))*(((745*x5/(x2*x3))^2 + 157.5*1e6)^0.5) - 1;
    g7  = (x2*x3/40) - 1;
    g8  = (5*x2/x1) - 1;
    g9  = (x1/(12*x2)) - 1;
    g10 = ((1.5*x6+1.9)/(x4)) - 1;
    g11 = ((1.1*x7+1.9)/(x5)) - 1;
    g = [g1, g2, g3, g4, g5, g6, g7, g8, g9, g10, g11];
    penalty = pf*(max(0,g1))^2 + pf*(max(0,g2))^2 + pf*(max(0,g3))^2 + ...
              pf*(max(0,g4))^2 + pf*(max(0,g5))^2 + pf*(max(0,g6))^2 + ...
              pf*(max(0,g7))^2 + pf*(max(0,g8))^2 + pf*(max(0,g9))^2 + ...
              pf*(max(0,g10))^2 + pf*(max(0,g11))^2;
    fitness = f + penalty;
end

function [f, g, penalty, fitness] = evalGearTrain(x)
    validateDim(x, 4, 'gear_train');
    xr = round(x);
    f = (1/6.931 - (xr(2)*xr(3)/(xr(1)*xr(4))))^2;
    g = [];
    penalty = 0;
    fitness = f;
end

function [f, g, penalty, fitness] = evalRollingBearing(x, pf)
    validateDim(x, 10, 'rolling_element_bearing');
    D = 160; d = 90; Bw = 30;
    Dm = x(1); Db = x(2); Z = round(x(3)); fi = x(4); f0 = x(5);
    KDmin = x(6); KDmax = x(7); ep = x(8); ee = x(9); xi = x(10);
    T = D - d - 2*Db;
    phio = 2*pi - acos(((((D-d)/2)-3*(T/4))^2 + (D/2-T/4-Db)^2 - (d/2+T/4)^2) ...
        / (2*((D-d)/2-3*(T/4))*(D/2-T/4-Db)));
    g = zeros(1, 9);
    g(1) = 1 + phio/(2*asin(Db/Dm)) - Z;
    g(2) = -2*Db + KDmin*(D-d);
    g(3) = -KDmax*(D-d) + 2*Db;
    g(4) = xi*Bw - Db;
    g(5) = -Dm + 0.5*(D+d);
    g(6) = -(0.5+ee)*(D+d) + Dm;
    g(7) = -0.5*(D-Dm-Db) + ep*Db;
    g(8) = 0.515 - fi;
    g(9) = 0.515 - f0;
    penalty = pf * sum(g(g>0).^2);
    gama = Db/Dm;
    fc = 37.91*((1+(1.04*((1-gama/1+gama)^1.72)*((fi*(2*f0-1)/f0* ...
        (2*fi-1))^0.41))^(10/3))^-0.3)*((gama^0.3*(1-gama)^1.39)/ ...
        (1+gama)^(1/3))*(2*fi/(2*fi-1))^0.41;
    if Db <= 25.4
        f = -fc*Z^(2/3)*Db^1.8;
    else
        f = -3.647*fc*Z^(2/3)*Db^1.4;
    end
    fitness = f + penalty;
end

function [f, g, penalty, fitness] = evalCantileverBeam(x, pf)
    validateDim(x, 5, 'cantilever_beam');
    g = 61/x(1)^3 + 37/x(2)^3 + 19/x(3)^3 + 7/x(4)^3 + 1/x(5)^3 - 1;
    penalty = pf * sum(g(g>0).^2);
    f = 0.0624 * sum(x);
    fitness = f + penalty;
end
