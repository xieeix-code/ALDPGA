# Data Provenance and Corrections

This note documents how the summary tables in `results/summary/` were assembled and verified from the archived MATLAB experiment workspaces, including corrections applied to archived intermediate CSV files. All published numbers in *Symmetry* 2026, 18(1), 64 (DOI: `10.3390/sym18010064`) remain unchanged at the paper's three-decimal reporting precision.

## 1. Engineering Summary Tables Rebuilt from Archived MAT Workspaces

The three engineering tables in `results/summary/engineering/` were recomputed directly from the 30 archived independent runs per algorithm (10 algorithms per problem; 900 archived runs in total) and exported at full IEEE-754 double precision (`%.17g`). All 220 published table entries match the *Symmetry* LaTeX manuscript to three decimal places (Spring: 70/70, Three-bar truss: 60/60, Cantilever beam: 90/90). Design-variable rows (`X1`–`Xk`) report cross-run arithmetic means across the 30 runs, matching the manuscript definition, and are not single-run best vectors.

### 1.1 Tension/Compression Spring Design — DE Mean Correction

- **Archived intermediate file**: `Engineering_Tension_mean.csv` (internal review archive, not redistributed).
- **Issue found**: The archived CSV contained manually appended ranking/blank rows, an orphan value `0.012665288` in the DE column on line 5, and a typo in the DE data cell (`0.012765288`), which exceeded the archived DE worst fitness (`0.012665839791039494`) and violated $\mathrm{best} \le \mathrm{mean} \le \mathrm{worst}$.
- **Recomputed full-precision values from `Engineering_Tension.mat` (30 runs)**:
  - `Best`: `0.012665232610815393`
  - `Mean`: `0.012665287736626733`
  - `Std` (sample, $n-1$): `1.3949968497140228e-07`
  - `Worst`: `0.012665839791039494`
- **Impact on published paper**: Both `0.012765288` and `0.012665287736626733` round to `0.013` at three decimal places; the published paper table is unaffected.
- **Impact on full-precision ranking**: Using unrounded ascending arithmetic means (recorded separately in `results/summary/engineering/engineering_mean_ranks.csv` with average-tie `tiedrank`), the top three algorithms on the tension/compression spring problem are:
  1. `DE` (`0.012665287736626733`)
  2. `GWO` (`0.012696169476693098`)
  3. `ALDPGA` (`0.01272135373374533`)
- **Regression safeguard**: `tests/verify_stage2_stats.m` enforces $\mathrm{best} \le \mathrm{mean} \le \mathrm{worst}$ and includes a negative test verifying that substituting `0.012765288` for DE mean is rejected.

### 1.2 Three-Bar Truss and Cantilever Beam

- **Three-bar truss (`three_bar_truss_summary.csv`)**: Rebuilt from `Engineering_Three-bar.mat` to remove manually appended blank/ranking rows present in the archived intermediate CSV (`maxDiff = 0` against archived MAT summary fields). Unrounded ascending mean top three: `DE`, `TOC`, `PSO`.
- **Cantilever beam (`cantilever_beam_summary.csv`)**: Rebuilt from `E_Cantilever.mat` because no intermediate CSV existed in the archived folder (`maxDiff = 0` against archived MAT summary fields). Unrounded ascending mean top three: `SAO`, `PSO`, `DE`.

## 2. CEC Summary CSV Standardization

All 20 CEC summary tables in `results/summary/cec/` (5 benchmark groups × 4 metrics = 3,600 numeric values) were standardized to lowercase English filenames (`cec2017_50d`, `cec2017_100d`, `cec2020_50d`, `cec2020_100d`, `cec2022_20d` with `_best`, `_mean`, `_std`, `_worst`) and cross-verified against the archived 30-run `*_Path.mat` workspaces (`0` failures; maximum relative difference `4.827e-15`).

- **CEC2017 50D / 100D**: 29 functions per group (`F1`, `F3`–`F30`; `F2` excluded per standard CEC2017 practice). For 100D, the archived `17CEC_ALDPGA_100D_mean.csv` and `17CEC_ALDPGA_100D_mean2.csv` had identical SHA-256 hashes; only the canonical table is published as `cec2017_100d_mean.csv`.
- **CEC2022 20D**: 12 functions (`F1`–`F12`). The archived review folder exported the mean table as `22CEC_ALDPGA_20D_mean2.csv`; it is published as `cec2022_20d_mean.csv` and traced by SHA-256 in `results/summary/cec/manifest.csv`.

## 3. Pure-CSV Statistical Verification

The reference tables in `results/summary/statistics/` were generated directly from `results/summary/cec/cec2017_100d_*.csv` without loading MAT workspaces:

- `wilcoxon_cec2017_100d.csv`, `friedman_mean_ranks_cec2017_100d.csv`, and `friedman_posthoc_aldpga_cec2017_100d.csv` reproduce the published Wilcoxon signed-rank ($n = 29$), Holm/FDR corrections, Friedman test ($p = 3.016 \times 10^{-25}$), mean ranks, and Bonferroni post-hoc results.
- `order_of_magnitude_cec2017_100d.csv` summarizes `++/+/--/-` comparisons between `ALDPGA` and all 9 baselines across `best`, `mean`, and `std`, matching the archived MAT-based `ALDPGA vs VO` results (`9/20/0/0`, `8/20/0/1`, `8/18/1/2`) identically on all 29 functions.
