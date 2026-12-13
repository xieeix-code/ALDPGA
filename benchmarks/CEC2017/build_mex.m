function buildInfo = build_mex(varargin)
% BUILD_MEX  Compile local benchmarks/CEC2017/cec17_func.cpp into a MEX file.
%   See benchmarks/CEC_SETUP.md for upstream source placement and patches.

    yearDir = fileparts(mfilename('fullpath'));
    addpath(fileparts(yearDir), '-begin');
    buildInfo = cec_build_helper('CEC2017', yearDir, 'cec17_func.cpp', 'cec17_func', varargin{:});
end
