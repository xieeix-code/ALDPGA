function [lb, ub, dim, fobj] = CEC22_D10(F)
% CEC22_D10  CEC2022 10-dimensional benchmark function interface.
%
%   [lb, ub, dim, fobj] = CEC22_D10(F) returns box bounds [-100, 100],
%   dimensionality dim = 10, and objective handle fobj for CEC2022 function
%   F (1..12; accepts integer or 'F1'..'F12').
%
%   Requires local cec22_func MEX and benchmarks/CEC2022/input_data/
%   (see benchmarks/CEC_SETUP.md).

    dim = 10;
    lb = -100;
    ub = 100;
    fIdx = parseCecFuncId(F, 1, 12, 'CEC2022');
    fobj = @(x) evalCec22(x, dim, fIdx);
end

function y = evalCec22(x, expectedDim, fIdx)
    if isvector(x)
        if numel(x) ~= expectedDim
            error('ALDPGA:InvalidDimension', 'Expected %d-element vector, got %d.', expectedDim, numel(x));
        end
        y = cec22_func(reshape(double(x), expectedDim, 1), fIdx);
    else
        if size(x, 2) ~= expectedDim
            error('ALDPGA:InvalidDimension', 'Expected N-by-%d matrix, got %d columns.', expectedDim, size(x, 2));
        end
        y = cec22_func(double(x)', fIdx);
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
