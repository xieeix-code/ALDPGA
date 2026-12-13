function buildInfo = build_mex(varargin)
% BUILD_MEX  Compile local benchmarks/CEC2022/cec22_func.cpp into a MEX file.
%   See benchmarks/CEC_SETUP.md for upstream source placement and patches.

    yearDir = fileparts(mfilename('fullpath'));
    addpath(fileparts(yearDir), '-begin');
    buildInfo = cec_build_helper('CEC2022', yearDir, 'cec22_func.cpp', 'cec22_func', varargin{:});
end
