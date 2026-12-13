# Third-Party Notices

The MIT License in `LICENSE` applies only to original code authored by Yuhang Xie in this repository (`algorithms/ALDPGA.m`, `algorithms/initialization.m`, `setup.m`, `demo.m`, `tests/verify_aldpga.m`, and repository documentation). It does not grant rights to any third-party software, toolboxes, or benchmark data.

## Stage 1 (Current Release)

No third-party source files or third-party datasets are redistributed in Stage 1.

1. **Initialization Function Provenance**
   - `algorithms/initialization.m` in this repository is an independent clean-room implementation of uniform box initialization written specifically for the public release.
   - Earlier internal research scripts used a third-party `initialization.m` originating from the Kepler Optimization Algorithm (KOA) demo 1.0 by Reda Mohamed and Mohamed Abdel-Basset (*Knowledge-Based Systems*, DOI: `10.1016/j.knosys.2023.110454`). That third-party file is **not** included or redistributed in this repository.

2. **Runtime Environment Dependencies**
   - **MATLAB** and **Statistics and Machine Learning Toolbox** (MathWorks, Inc.): `algorithms/ALDPGA.m` calls `random('Normal', ...)` inside its local `levy` helper function. Both MATLAB and its toolboxes are proprietary commercial software governed by MathWorks license terms and are not distributed here.

## Stage 2 (Planned Reproducibility Materials)

Baseline metaheuristic implementations (PGA, GA, PSO, DE, GWO, VO, TOC, SAO, RIME) and CEC benchmark suites (CEC2017, CEC2020, CEC2022) are not included in Stage 1. Any third-party code or benchmark data introduced in Stage 2 will be audited for redistribution rights and documented here with original authors, publication citations, license terms, and modification notes (or acquisition instructions where redistribution is not permitted).
