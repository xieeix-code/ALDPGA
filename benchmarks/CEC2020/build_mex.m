function buildInfo = build_mex(varargin)
% BUILD_MEX  Compile local benchmarks/CEC2020/cec20_func.cpp into a MEX file.
%   See benchmarks/CEC_SETUP.md for upstream source placement and patches.

    yearDir = fileparts(mfilename('fullpath'));
    addpath(fileparts(yearDir), '-begin');
    buildInfo = cec_build_helper('CEC2020', yearDir, 'cec20_func.cpp', 'cec20_func', varargin{:});
end
