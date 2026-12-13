function [lb, ub, dim, fobj] = CEC20_D100(F)
% CEC20_D100  CEC2020 100-dimensional benchmark function interface.
%
%   [lb, ub, dim, fobj] = CEC20_D100(F) returns box bounds [-100, 100],
%   dimensionality dim = 100, and objective handle fobj for CEC2020 function
%   F (1..10; accepts integer or 'F1'..'F10').
%
%   Requires local cec20_func MEX and benchmarks/CEC2020/input_data/
%   (see benchmarks/CEC_SETUP.md).

    dim = 100;
    lb = -100;
    ub = 100;
    fIdx = parseCecFuncId(F, 1, 10, 'CEC2020');
    fobj = @(x) evalCec20(x, dim, fIdx);
end

function y = evalCec20(x, expectedDim, fIdx)
    if isvector(x)
        if numel(x) ~= expectedDim
            error('ALDPGA:InvalidDimension', 'Expected %d-element vector, got %d.', expectedDim, numel(x));
        end
        y = cec20_func(reshape(double(x), expectedDim, 1), fIdx);
    else
        if size(x, 2) ~= expectedDim
            error('ALDPGA:InvalidDimension', 'Expected N-by-%d matrix, got %d columns.', expectedDim, size(x, 2));
        end
        y = cec20_func(double(x)', fIdx);
    end
end

function id = parseCecFuncId(F, minId, maxId, suiteName)
    if ischar(F) || isstring(F)
        s = upper(strtrim(char(F)));
        if startsWith(s, 'F')
            s = s(2:end);
        end
        id = str2double(s);
    else
        id = double(F);
    end
    if ~isscalar(id) || ~isfinite(id) || id ~= floor(id) || id < minId || id > maxId
        error('ALDPGA:InvalidFunctionId', '%s supports functions %d..%d.', suiteName, minId, maxId);
    end
end
