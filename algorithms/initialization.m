function positions = initialization(N, dim, ub, lb)
% INITIALIZATION  Uniformly sample an initial population within box bounds.
%
%   positions = INITIALIZATION(N, dim, ub, lb) generates an N-by-dim matrix
%   of uniformly distributed candidate solutions in [lb, ub].
%
%   Inputs:
%     N   - Population size (positive integer scalar).
%     dim - Problem dimensionality (positive integer scalar).
%     ub  - Upper bound: finite scalar or length-dim numeric vector.
%     lb  - Lower bound: finite scalar or length-dim numeric vector.
%
%   Output:
%     positions - N-by-dim double matrix with lb <= positions <= ub.

    if ~isscalar(N) || ~isnumeric(N) || ~isfinite(N) || N < 1 || N ~= floor(N)
        error('ALDPGA:InvalidPopulationSize', 'N must be a positive integer scalar.');
    end
    if ~isscalar(dim) || ~isnumeric(dim) || ~isfinite(dim) || dim < 1 || dim ~= floor(dim)
        error('ALDPGA:InvalidDimension', 'dim must be a positive integer scalar.');
    end
    if ~isnumeric(lb) || ~isnumeric(ub) || ~all(isfinite(lb(:))) || ~all(isfinite(ub(:)))
        error('ALDPGA:InvalidBounds', 'lb and ub must contain finite numeric values.');
    end

    lb = double(reshape(lb, 1, []));
    ub = double(reshape(ub, 1, []));

    if isscalar(lb)
        lb = repmat(lb, 1, dim);
    elseif numel(lb) ~= dim
        error('ALDPGA:InvalidLowerBoundLength', ...
            'lb must be a scalar or have length dim (%d).', dim);
    end

    if isscalar(ub)
        ub = repmat(ub, 1, dim);
    elseif numel(ub) ~= dim
        error('ALDPGA:InvalidUpperBoundLength', ...
            'ub must be a scalar or have length dim (%d).', dim);
    end

    if any(lb > ub)
        error('ALDPGA:InvertedBounds', 'Every element of lb must be <= ub.');
    end

    % Column-major rand(N, dim) matches sequential per-column sampling order
    positions = rand(N, dim) .* (ub - lb) + lb;
end
