# ALDPGA

[English](README.md) | [简体中文](README_CN.md)

**ALDPGA（Adam–Lévy 动态植物生长算法，Adam–Lévy Dynamic Plant Growth Algorithm）** 的官方 MATLAB 实现与论文复现包，对应发表于 *Symmetry* 的论文：

> Yuhang Xie, Wei Li, Bin Qin, and Shang Gao, "An Enhanced Plant Growth Algorithm with Adam Learning, Lévy Flight, and Dynamic Stage Control," *Symmetry*, vol. 18, no. 1, art. 64, 2026. DOI: [10.3390/sym18010064](https://doi.org/10.3390/sym18010064)

## 研究海报（Poster）

<img src="ALDPGA.png" style="zoom:100%;" alt="ALDPGA.png" />

## 算法简介

ALDPGA 在原植物生长算法（PGA）双区种群框架基础上引入三项协同改进：

- **光照区（Algorithm 1）**：通过 Sigmoid 概率调度，从原 PGA 的细胞有丝分裂与生长素重分配平滑过渡到基于 Adam 代理方向估计的局部精细搜索，并结合 Metropolis 准则概率接受劣解。
- **阴影区（Algorithm 2）**：基于全局种群均值偏移方向与 Adam 矩估计更新引导点，配合自适应逐维候选选择与贪心接受机制强化全局探索。
- **细胞伸长与分段 Lévy 飞行阶段（Algorithm 3）**：通过 Sigmoid 概率函数在曲率引导的细胞伸长与分段 Mantegna Lévy 飞行之间动态切换。

<table>
  <tr>
    <td align="center" valign="top" width="50%">
      <b>双区细胞生长更新机制示意图</b>：展示光照区有丝分裂与子代择优保留、阴影区全局探索与候选替换的协同过程。
      <br /><br />
      <img src="figure/cell2.png" width="100%" style="zoom:100%;" alt="cell2.png" />
    </td>
    <td align="center" valign="top" width="50%">
      <b>ALDPGA 算法流程图</b>：展示光照区更新、阴影区 Adam 引导搜索、细胞伸长与 Lévy 飞行切换及种群更新的完整执行流程。
      <br /><br />
      <img src="figure/Flow_Diagram.png" width="100%" style="zoom:100%;" alt="Flow_Diagram.png" />
    </td>
  </tr>
</table>

## 主要实验结果

### 主图展示

<table>
  <tr>
    <td align="center" valign="top" width="50%">
      <b>CEC2017（100 维）收敛曲线</b>：覆盖 F3–F30 共 28 个测试函数上 ALDPGA 与 9 种基线算法的平均最优收敛过程。
      <br /><br />
      <img src="figure/cc2017_all30.png" width="380" style="zoom:100%;" alt="cc2017_all30.png" />
    </td>
    <td align="center" valign="top" width="50%">
      <b>CEC2017（100 维）稳定性箱线图</b>：对应 F3–F30 共 28 个测试函数 30 次独立运行的适应度分布。
      <br /><br />
      <img src="figure/stab2017_all30.png" width="380" style="zoom:100%;" alt="stab2017_all30.png" />
    </td>
  </tr>
</table>

---

### 主表展示

**Table 5 — CEC2020（100 维）10 种算法对比结果**：展示各算法的均值（`Mean`）与标准差（`Std`），ALDPGA 在 10 个测试函数中的 9 个取得第 1 名。

<img src="figure/Table_05_p25.png" style="zoom:100%;" alt="Table_05_p25.png" />

## 仓库结构

标为`（仅本地）`的目录与文件已纳入 `.gitignore`，本仓库不直接再分发，也不会提交入库。

```text
ALDPGA/
├── README.md、README_CN.md、ALDPGA.png、CITATION.cff、LICENSE、THIRD_PARTY_NOTICES.md、.gitignore
├── figure/                                   # 正式论文图表截图
├── setup.m、demo.m
├── algorithms/
│   ├── ALDPGA.m、initialization.m            # 核心主函数与独立初始化函数
│   └── baselines/
│       ├── README.md                         # 9 个基线的论文 DOI、来源与许可状态
│       ├── register_baselines.m              # 本地外部基线注册工具
│       ├── validate_baselines.m              # 标量与行向量双边界契约校验
│       └── external/                         # （仅本地）第三方基线 .m 实现
├── benchmarks/
│   ├── CEC_SETUP.md                          # P. N. Suganthan 官方获取与本地修补指南
│   ├── cec_input_manifest.csv                # 547 个存档 input_data TXT 的 SHA-256 清单
│   ├── cec_reference_values.csv              # 180 项固定输入数值回归参考值
│   ├── cec_build_helper.m、cec_validate_helper.m
│   ├── CEC2017/                              # CEC17_D{10,30,50,100}.m、build_mex.m、validate_cec2017.m
│   ├── CEC2020/                              # CEC20_D{10,30,50,100}.m、build_mex.m、validate_cec2020.m
│   ├── CEC2022/                              # CEC22_D{10,20}.m、build_mex.m、validate_cec2022.m
│   └── engineering/                          # engineering_problems.m（8 题统一接口）、evaluate_engineering_constraints.m
├── experiments/
│   ├── comparison/                           # run_cec2017.m、run_cec2020.m、run_cec2022.m、run_cec_suite.m
│   ├── engineering/                          # run_engineering.m（默认运行论文 3 题 [1, 3, 8]）
│   └── statistics/
│       ├── wilcoxon_friedman/                # run_wilcoxon_friedman.m（纯 CSV）
│       └── order_of_magnitude/               # run_order_of_magnitude.m（纯 CSV ++/+/--/-）
├── analysis/                                 # plot_boxplot.m、plot_engineering_results.m、export_latex_table.m
├── results/summary/
│   ├── cec/                                  # 5 组 × 4 指标共 20 张 CSV + manifest.csv
│   ├── engineering/                          # 3 道论文工程题重建表 + engineering_mean_ranks.csv
│   └── statistics/                           # Wilcoxon/Friedman/数量级参考 CSV + data_corrections.md
├── tests/                                    # verify_aldpga.m、verify_stage2_stats.m、verify_engineering.m、verify_cec_and_baselines.m
└── outputs/                                  # （仅本地）运行日志、重跑 CSV 与临时编译文件
```

## 运行环境与依赖

- **MATLAB**：已在 Windows（`PCWIN64`）下的 **MATLAB R2025b Update 5**（`25.2.0.3177638`）实测通过。
- **Statistics and Machine Learning Toolbox**（必需）：
  - `algorithms/ALDPGA.m` 第 506–507 行（原公开提交 `059b945` 第 497–498 行）局部函数 `levy` 中的 `random('Normal', ...)`；
  - `run_wilcoxon_friedman.m` 中的 `signrank`、`tiedrank`、`friedman`、`multcompare`，以及 `analysis/plot_boxplot.m` 中的 `boxplot`。
- **Parallel Computing Toolbox**（可选）：仅在传入 `'UseParallel', true` 时需要；入口会复用而非关闭调用者已有的并行池。
- **Deep Learning Toolbox**（可选）：仅在运行外部未修改版 `RIME.m`（调用 `normr()`）时需要。
- **本地第三方依赖（不随仓库再分发）**：
  - **9 个基线算法**（`PGA`、`GA`、`PSO`、`DE`、`GWO`、`VO`、`TOC`、`SAO`、`RIME`）：详见 [algorithms/baselines/README.md](algorithms/baselines/README.md)。
  - **CEC 2017/2020/2022 C++ 源码与 547 个 `input_data/*.txt`（53.59 MiB）**：详见 [benchmarks/CEC_SETUP.md](benchmarks/CEC_SETUP.md)。

## 快速开始（零外部依赖，开箱即跑）

以下命令在干净克隆的仓库根目录即可直接运行，无需任何外部基线源码或 CEC 数据：

```matlab
% 1. 配置仓库路径
setup

% 2. 运行第一阶段最小独立示例（10D 平移球面函数，rng(42,'twister')）
demo

% 3. 运行纯 CSV 统计分析，直接复现论文统计检验表
wf  = run_wilcoxon_friedman();
oom = run_order_of_magnitude('cec2017_100d');

% 4. 在论文 3 道工程题上独立运行 ALDPGA（快速烟雾参数）
eng = run_engineering('NumRuns', 2, 'PopSize', 10, 'MaxIter', 10);

% 5. 运行全部 4 套验收测试（日志写入 outputs/）
run(fullfile('tests', 'verify_aldpga.m'))
run(fullfile('tests', 'verify_stage2_stats.m'))
run(fullfile('tests', 'verify_engineering.m'))
run(fullfile('tests', 'verify_cec_and_baselines.m'))
```

### 完整 CEC 与多算法对比本地配置

1. 按 [benchmarks/CEC_SETUP.md](benchmarks/CEC_SETUP.md) 将官方 `cec*_func.cpp` 与 `input_data/` 放入 `benchmarks/CEC2017/`、`CEC2020/`、`CEC2022/`，按年份路径编译（例如 `run(fullfile('benchmarks', 'CEC2017', 'build_mex.m'))`，不要直接调用裸命令 `build_mex`），并执行 `validate_cec2017()`、`validate_cec2020()`、`validate_cec2022()`。
2. 按 [algorithms/baselines/README.md](algorithms/baselines/README.md) 将本地基线 `.m` 放入 `algorithms/baselines/external/`，执行 `register_baselines()` 与 `validate_baselines()`。
3. 按论文配置（`PopSize = 30`、`MaxIter = 3000`、`NumRuns = 30`、`rng(m, 'twister')`）运行：
   ```matlab
   res17 = run_cec2017('Dim', 100, 'Mode', 'comparison');
   res20 = run_cec2020('Dim', 100, 'Mode', 'comparison');
   res22 = run_cec2022('Dim', 20,  'Mode', 'comparison');
   resEng = run_engineering('Problems', [1, 3, 8], 'Algorithms', ...
       {'GWO','TOC','PSO','GA','DE','RIME','SAO','VO','PGA','ALDPGA'});
   ```

所有运行日志、LaTeX 导出表及重跑结果统一写入 `outputs/`（已由 `.gitignore` 忽略）。`analysis/plot_boxplot.m` 与 `analysis/plot_engineering_results.m` 需要完整运行或本地存档 MAT 中的逐次最终值与逐代收敛曲线，汇总 CSV 仅包含聚合统计量。

## 主函数接口

```matlab
[Fbest, Xbest, CNVG] = ALDPGA(N, T, lb, ub, dim, fobj)
```

| 参数 / 返回值 | 说明 |
|---|---|
| `N` | 种群规模（正整数） |
| `T` | 最大迭代次数（正整数） |
| `lb`、`ub` | 搜索下界与上界（标量或 `1 × dim` 行向量） |
| `dim` | 问题维度（正整数） |
| `fobj` | 目标函数句柄，输入 `1 × dim` 行向量，返回待最小化的标量适应度值 |
| `Fbest` | 最优目标函数值 |
| `Xbest` | 最优解向量（`1 × dim`） |
| `CNVG` | 逐代最优收敛曲线（`1 × T`） |

## 复现进度与实测验证矩阵

| 模块范围 | 验证方式 | 实测环境与结论 |
|---|---|---|
| 核心 `ALDPGA` 与 `initialization` | 交互式单测、原 KOA 对照、`1e7e9bb` vs `e43de23` 逐位对照 | **通过**（Windows `PCWIN64`，MATLAB R2025b Update 5；本机 `matlab -batch` 启动超时，标记为批处理未运行） |
| CEC 汇总表（5 组 20 张 CSV，3,600 个值） | 对照存档 30 次 MAT 重算 + 纯 CSV 回归 | **通过**（`0` 失败，`maxRel = 4.827e-15`；未完整重跑 3,000 代实验） |
| 工程汇总表与接口（3 道论文题，220 个值） | 从存档 30 次 MAT 重建 + 900 次目标值反算 | **通过**（论文三位小数 220/220 吻合；修正弹簧 DE 均值错值并设负例拦截，详见 [data_corrections.md](results/summary/statistics/data_corrections.md)） |
| 统计检验（Wilcoxon、Holm/FDR、Friedman、事后比较、数量级） | 纯 CSV 复现 + 对照存档 MAT（`ALDPGA vs VO`） | **通过**（$n = 29$，Friedman $p = 3.016 \times 10^{-25}$，与定稿表格一致） |
| CEC 接口、547 文件清单与 180 项固定输入参考 | SHA-256 核验、切目录 MEX 重载、固定输入回归、空/缺依赖与烟雾测试 | Windows `PCWIN64`（存档 `mexw64`）**通过**；**Linux/macOS 未测试** |
| 消融实验 | 变体映射与两套表格核查 | **暂留本地**（核清前不公开） |

## 已知数值说明与数据修正

1. **第一阶段公开版 `ALDPGA.m` 保留的两项边界行为**（严格保持与提交 `059b945` 一致）：
   - **曲率零分母**（`algorithms/ALDPGA.m` 第 139 行；`059b945` 第 111 行）：`mean(fitness_s)/Fbest + epsilon` 在加 `epsilon` 前执行除法；恒零目标函数实测 5/5 代 `Curvaure` 为 `NaN`，因边界截断与贪心选择，`Fbest`/`Xbest`/`CNVG` 表面仍有限。
   - **`levy` 前的 `beta` 复用**（第 236、408、380 行；`059b945` 第 215、397、368 行）：有丝分裂/伸长分支将 `beta` 覆写为 $\pm 1$；调用 `levy(N, dim, beta)` 传入 3 实参，`nargin < 3` 不成立，传入 `-1` 时 `gamma(0)` 导致 `sigma_u = NaN` 与非有限 `Step`（50 代插桩实测 26 次调用中 20 次触发 `NaN`，`CNVG` 表面仍有限）。
2. **工程题说明**：
   - **弹簧（第 1 题）**：存档 300 次运行在惩罚系数 $10^6$（`paper_1e6`）下 300/300 匹配，历史 $10^3$（`legacy_1e3`）仅匹配 132/300。原中间表 DE 均值错值 `0.012765288`（高于最差值 `0.012665839791039494`）已修正为完整双精度 `0.012665287736626733`，详见 [data_corrections.md](results/summary/statistics/data_corrections.md)。
   - **三杆桁架（第 3 题）**：存档 300 个最终解全部可行，在 `archive_1e101`（$10^{101}$）与 `unified_1e6`（$10^6$）下均 300/300 匹配；两套配置均可选。保留原计算顺序 `sqrt(2)*x1^2`（改写为 `sqrt(2)*x1*x1` 会在 89/300 个存档解上引入最大 $4.441 \times 10^{-16}$ 的正残差，在 $10^{101}$ 惩罚下放大至 $1.972 \times 10^{70}$）。

## 引用方式

机器可读引用元数据见 [CITATION.cff](CITATION.cff)，论文 BibTeX 如下：

```bibtex
@article{xie2026aldpga,
  author  = {Xie, Yuhang and Li, Wei and Qin, Bin and Gao, Shang},
  title   = {An Enhanced Plant Growth Algorithm with Adam Learning, L{\'e}vy Flight, and Dynamic Stage Control},
  journal = {Symmetry},
  volume  = {18},
  number  = {1},
  pages   = {64},
  year    = {2026},
  doi     = {10.3390/sym18010064},
  url     = {https://www.mdpi.com/2073-8994/18/1/64}
}
```

## 许可协议

本仓库中由 Yuhang Xie 独立编写的源码与文档采用 **MIT License**（`Copyright (c) 2025-2026 Yuhang Xie`），详见 [LICENSE](LICENSE)。第三方软件、基准与工具箱边界详见 [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)。
