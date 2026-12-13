function report = validate_cec2020(varargin)
% VALIDATE_CEC2020  Validate CEC2020 wrappers, local input_data manifest,
%   MEX reload, and fixed-input numerical regression.

    yearDir = fileparts(mfilename('fullpath'));
    addpath(fileparts(yearDir), '-begin');
    report = cec_validate_helper('CEC2020', yearDir, 'cec20_func', ...
        [10, 30, 50, 100], 1:10, varargin{:});
end
