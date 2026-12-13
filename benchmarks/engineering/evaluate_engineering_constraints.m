function [isFeasible, violation, g, details] = evaluate_engineering_constraints(problemId, x, penaltyConfig)
% EVALUATE_ENGINEERING_CONSTRAINTS  Evaluate per-problem feasibility and
%   constraint violation for any of the 8 engineering benchmarks.
%
%   [isFeasible, violation, g, details] = EVALUATE_ENGINEERING_CONSTRAINTS(problemId, x)
%   [isFeasible, violation, g, details] = EVALUATE_ENGINEERING_CONSTRAINTS(problemId, x, penaltyConfig)
%
%   Inputs:
%     problemId     - Problem ID (1..8) or problem key string.
%     x             - Decision vector of exact length dim.
%     penaltyConfig - Optional penalty configuration passed to engineering_problems.
%
%   Outputs:
%     isFeasible - Logical scalar: true iff all constraints satisfy g <= 0
%                  (always true for unconstrained problem 6 gear_train) and
%                  all residuals are finite.
%     violation  - L1 total positive constraint violation sum(max(0, g)).
%     g          - Raw constraint residual row vector (empty for problem 6).
%     details    - Struct with rawObjective, penalty, fitness, maxViolation,
%                  l2Violation, boundsFeasible, penaltyFactor, penaltyConfig.

    if nargin < 3
        penaltyConfig = 'default';
    end

    [lb, ub, dim, ~, info] = engineering_problems(problemId, penaltyConfig);
    if ~isnumeric(x) || numel(x) ~= dim
        error('ALDPGA:InvalidVectorLength', ...
            'Problem %d (%s) requires %d variables, got %d.', ...
            info.id, info.key, dim, numel(x));
    end

    xRow = double(reshape(x, 1, dim));
    [f, g, penalty, fitness] = info.evalDetail(xRow);

    if isempty(g)
        posViol = 0;
        isFeasible = isfinite(f);
        violation = 0;
        maxViol = 0;
        l2Viol = 0;
    else
        posViol = max(0, g);
        isFeasible = all(isfinite(g)) && all(g <= 0);
        violation = sum(posViol);
        maxViol = max(posViol);
        l2Viol = sqrt(sum(posViol .^ 2));
    end

    boundsFeasible = all(isfinite(xRow)) && all(xRow >= lb) && all(xRow <= ub);

    details = struct( ...
        'problemId', info.id, ...
        'problemKey', info.key, ...
        'rawObjective', f, ...
        'penalty', penalty, ...
        'fitness', fitness, ...
        'maxViolation', maxViol, ...
        'l2Violation', l2Viol, ...
        'boundsFeasible', boundsFeasible, ...
        'penaltyFactor', info.penaltyFactor, ...
        'penaltyConfig', info.penaltyConfig, ...
        'penaltySource', info.penaltySource);
end
