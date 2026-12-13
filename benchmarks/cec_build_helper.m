function buildInfo = cec_build_helper(suiteYear, yearDir, cppFileName, mexName, varargin)
% CEC_BUILD_HELPER  Compile a local CEC C++ benchmark MEX from its year folder.
%
%   buildInfo = CEC_BUILD_HELPER(suiteYear, yearDir, cppFileName, mexName, ...)
%   compiles fullfile(yearDir, cppFileName) into fullfile(yearDir, [mexName '.' mexext]).
%
%   Name-Value Options:
%     'PatchMallocHeader' - Replace <malloc.h> with <stdlib.h> in a temporary
%                           build copy under outputs/mex_build/ without
%                           modifying the original file (default: ismac).
%     'Strict'            - Throw an error if source or compiler is missing
%                           (default: false; returns status struct instead).

    p = inputParser;
    addParameter(p, 'PatchMallocHeader', ismac, @islogical);
    addParameter(p, 'Strict', false, @islogical);
    parse(p, varargin{:});
    opt = p.Results;

    rootDir = fileparts(fileparts(yearDir));
    srcPath = fullfile(yearDir, cppFileName);
    outMexPath = fullfile(yearDir, [mexName '.' mexext]);

    compilerName = 'none';
    try
        cc = mex.getCompilerConfigurations('C++', 'Selected');
        if ~isempty(cc)
            compilerName = cc(1).Name;
        end
    catch
    end

    buildInfo = struct( ...
        'suite', suiteYear, ...
        'platform', computer, ...
        'matlabVersion', version, ...
        'compiler', compilerName, ...
        'sourcePath', srcPath, ...
        'mexPath', outMexPath, ...
        'patchedMallocHeader', false, ...
        'status', 'not_built', ...
        'message', '');

    if ~isfile(srcPath)
        buildInfo.status = 'missing_source';
        buildInfo.message = sprintf( ...
            'Local source not found: %s. See benchmarks/CEC_SETUP.md.', srcPath);
        if opt.Strict
            error('ALDPGA:MissingCecSource', '%s', buildInfo.message);
        end
        return;
    end

    compilePath = srcPath;
    if opt.PatchMallocHeader
        srcText = fileread(srcPath);
        if contains(srcText, '<malloc.h>')
            tmpDir = fullfile(rootDir, 'outputs', 'mex_build', suiteYear);
            if ~isfolder(tmpDir), mkdir(tmpDir); end
            compilePath = fullfile(tmpDir, cppFileName);
            patchedText = strrep(srcText, '<malloc.h>', '<stdlib.h>');
            fid = fopen(compilePath, 'w', 'n', 'UTF-8');
            if fid == -1
                error('ALDPGA:WriteFailed', 'Cannot write temporary build file: %s', compilePath);
            end
            cleanupFid = onCleanup(@() fclose(fid)); %#ok<NASGU>
            fwrite(fid, patchedText, 'char');
            clear cleanupFid;
            buildInfo.patchedMallocHeader = true;
        end
    end

    try
        clear(mexName);
        mex('-outdir', yearDir, '-output', mexName, compilePath);
        buildInfo.status = 'built';
        buildInfo.message = sprintf('Compiled %s successfully.', outMexPath);
    catch ME
        buildInfo.status = 'build_failed';
        buildInfo.message = ME.message;
        if opt.Strict
            rethrow(ME);
        end
    end
end
