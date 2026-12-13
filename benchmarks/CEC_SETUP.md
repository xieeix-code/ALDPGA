# CEC 2017 / 2020 / 2022 Local Setup and MEX Verification Guide

To keep this repository lightweight and respect third-party licensing boundaries, the upstream `cec*_func.cpp` sources, compiled MEX binaries (`*.mex*`), and the 547 `input_data/*.txt` files (53.59 MiB) are **not redistributed** here. All local benchmark data and compiled binaries placed in `benchmarks/CEC*/` are ignored by `.gitignore`.

This repository provides:

- Clean-room MATLAB dimension wrappers (`CEC17_D{10,30,50,100}.m`, `CEC20_D{10,30,50,100}.m`, `CEC22_D{10,20}.m`)
- Per-year MEX build helpers (`build_mex.m`) and validators (`validate_cec2017.m`, `validate_cec2020.m`, `validate_cec2022.m`)
- SHA-256 input manifest (`benchmarks/cec_input_manifest.csv`, 547 archived files)
- Fixed-input numerical reference table (`benchmarks/cec_reference_values.csv`)

## 1. Official Upstream Sources

Download the official C/C++ MEX sources and `input_data/` directories from P. N. Suganthan's CEC benchmark repositories:

| Suite | Official Repository | Local Target Directory | Required Files |
|---|---|---|---|
| CEC2017 | [P-N-Suganthan/CEC2017-BoundContrained](https://github.com/P-N-Suganthan/CEC2017-BoundContrained) | `benchmarks/CEC2017/` | `cec17_func.cpp`, `input_data/` (328 TXT files) |
| CEC2020 | [P-N-Suganthan/2020-Bound-Constrained-Opt-Benchmark](https://github.com/P-N-Suganthan/2020-Bound-Constrained-Opt-Benchmark) | `benchmarks/CEC2020/` | `cec20_func.cpp`, `input_data/` (165 TXT files) |
| CEC2022 | [P-N-Suganthan/2022-SO-BO](https://github.com/P-N-Suganthan/2022-SO-BO) | `benchmarks/CEC2022/` | `cec22_func.cpp`, `input_data/` (54 TXT files) |

**Important version check (especially CEC2020 50D / 100D)**: Run the validator below to compare every downloaded `input_data/*.txt` against `benchmarks/cec_input_manifest.csv`. Any missing, extra, or hash-mismatched files are reported explicitly. Do **not** label runs executed on modified or alternate `input_data/` files as exact original-paper reproductions.

**Do not flatten `input_data/` across years**: 84 filenames appear in multiple years with different contents. Always keep each year's `input_data/` inside its own `benchmarks/CEC20XX/` directory.

## 2. Recommended Local C++ Patches Before Compiling

Before running `build_mex`, inspect your local copy of `cec17_func.cpp`, `cec20_func.cpp`, and `cec22_func.cpp` (never modify archived originals) and apply these portability and safety fixes as needed:

1. **Cross-platform header (`<malloc.h>` → `<stdlib.h>`)**: Upstream sources include `<malloc.h>` (CEC2017 line 17; CEC2020/CEC2022 line 15), which is unavailable on macOS/Clang toolchains. Replace with `#include <stdlib.h>` (or `#if defined(__APPLE__) #include <stdlib.h> #else #include <malloc.h> #endif`).
2. **Fail fast on `fopen` failure**: Upstream code calls `printf` on `fopen == NULL` and proceeds to `fscanf(NULL, ...)`, crashing MATLAB. Replace with `mexErrMsgIdAndTxt("CEC:FileOpenFailed", "Cannot open %s", FileName);` and always call `fclose(fpt)` after reading.
3. **Check `fscanf` return counts and free `SS` cache**: Verify each `fscanf` call returns `1`. Free `SS` before reallocating across function/dimension switches and register a `mexAtExit` cleanup handler to release `OShift`, `M`, `y`, `z`, `x_bound`, and `SS`.
4. **Respect actual data group counts (do not zero-pad or duplicate data)**:
   - **CEC2017 F20 (`hf10`)**: Upstream `if (func_num < 20)` misroutes `F20` into the 10-group composite reader, even though archived `M_20_D*.txt` and `shift_data_20.txt` contain only **1** group. Restrict reading to `func_num <= 20` (1 group) rather than reading past EOF.
   - **CEC2022 F9–F12 (`cf01`, `cf02`, `cf06`, `cf07`)**: Upstream sets `cf_num = 12`, whereas archived `M_{9..12}_D{10,20}.txt` and `shift_data_{9..12}.txt` contain **10** groups (and `D2` contains 8 groups; the functions use at most 6 components). Bound the read loop to the actual available component count without padding or duplicating data.

## 3. Compile MEX and Validate

From MATLAB (in the repository root):

```matlab
% Build per year (compiles local cec*_func.cpp into the same year directory)
run(fullfile('benchmarks', 'CEC2017', 'build_mex.m'))
run(fullfile('benchmarks', 'CEC2020', 'build_mex.m'))
run(fullfile('benchmarks', 'CEC2022', 'build_mex.m'))

% Validate manifest SHA-256 hashes, directory-switch reload, and fixed-input regression
r17 = validate_cec2017();
r20 = validate_cec2020();
r22 = validate_cec2022();
```

## 4. Working Directory, Caching, and Parallel Notes

- All three CEC MEX implementations open `input_data/` relative to MATLAB's **current working directory (`pwd`)** and cache loaded matrices in static globals keyed only by `(dim, func_num)`.
- Always switch `pwd` to the target `benchmarks/CEC20XX/` folder (with `onCleanup` restoration) and run `clear('cec17_func')` / `clear('cec20_func')` / `clear('cec22_func')` after changing data directories.
- In parallel runs (`parfor`), verify `pwd` and `which cec*_func` inside worker processes as well as the main process.

## 5. Platform Compatibility Matrix

| Platform | Status | Notes |
|---|---|---|
| Windows (`PCWIN64`, MATLAB R2025b Update 5) | Verified (archived MEX + manifest + fixed-input reference) | See `benchmarks/cec_reference_values.csv` |
| Linux (`GLNXA64`) | Not tested in this release | Requires local GCC/Clang `build_mex` and `validate_cec*` run |
| macOS (`MACA64` / `MACI64`) | Not tested in this release | Requires `<stdlib.h>` patch before `build_mex` |
