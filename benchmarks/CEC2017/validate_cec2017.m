function report = validate_cec2017(varargin)
% VALIDATE_CEC2017  Validate CEC2017 wrappers, local input_data manifest,
%   MEX reload, and fixed-input numerical regression.

    yearDir = fileparts(mfilename('fullpath'));
    addpath(fileparts(yearDir), '-begin');
    report = cec_validate_helper('CEC2017', yearDir, 'cec17_func', ...
        [10, 30, 50, 100], [1, 3:30], varargin{:});
end
