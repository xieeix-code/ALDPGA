function report = validate_cec2022(varargin)
% VALIDATE_CEC2022  Validate CEC2022 wrappers, local input_data manifest,
%   MEX reload, and fixed-input numerical regression.

    yearDir = fileparts(mfilename('fullpath'));
    addpath(fileparts(yearDir), '-begin');
    report = cec_validate_helper('CEC2022', yearDir, 'cec22_func', ...
        [10, 20], 1:12, varargin{:});
end
