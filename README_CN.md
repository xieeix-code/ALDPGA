# ALDPGA

[English](README.md) | [简体中文](README_CN.md)

**ALDPGA（Adam–Lévy 动态植物生长算法，Adam–Lévy Dynamic Plant Growth Algorithm）** 的官方 MATLAB 实现，对应发表于 *Symmetry* 的论文：

> Yuhang Xie, Wei Li, Bin Qin, and Shang Gao, "An Enhanced Plant Growth Algorithm with Adam Learning, Lévy Flight, and Dynamic Stage Control," *Symmetry*, vol. 18, no. 1, art. 64, 2026. DOI: [10.3390/sym18010064](https://doi.org/10.3390/sym18010064)

<img src="https://github.com/user-attachments/assets/e646f626-30ca-484c-81bf-534dd307e311" style="zoom:100%;" alt="ALDPGA 流程图" />

## 算法简介

ALDPGA 在原植物生长算法（PGA）双区种群框架基础上引入三项协同改进：

- **光照区（Algorithm 1）**：通过 Sigmoid 概率调度，从原 PGA 的细胞有丝分裂与生长素重分配平滑过渡到基于 Adam 代理方向估计的局部精细搜索，并结合 Metropolis 准则概率接受劣解。
- **阴影区（Algorithm 2）**：基于全局种群均值偏移方向与 Adam 矩估计更新引导点，配合自适应逐维候选选择与贪心接受机制强化全局探索。
- **细胞伸长与分段 Lévy 飞行阶段（Algorithm 3）**：通过 Sigmoid 概率函数在曲率引导的细胞伸长与分段 Mantegna Lévy 飞行之间动态切换。

## 仓库结构（第一阶段）

```text
ALDPGA/
├── algorithms/
│   ├── ALDPGA.m               # 公开版核心主函数（严格保持原数值逻辑）
│   └── initialization.m       # 独立实现的均匀盒约束初始化函数
├── tests/
│   └── verify_aldpga.m        # 批处理与交互式共用的验收脚本
├── setup.m                    # 将 algorithms/ 加入 MATLAB 路径
├── demo.m                     # 10 维平移球面函数最小可运行示例
├── README.md                  # 英文主说明文档
├── README_CN.md               # 中文说明文档
├── CITATION.cff               # 软件与论文引用元数据
├── LICENSE                    # MIT 许可证（自有代码署名 Yuhang Xie）
├── THIRD_PARTY_NOTICES.md     # 来源边界与第三方依赖说明
└── .gitignore                 # 忽略 outputs/、MAT/FIG 与 MEX 编译产物
```

## 运行环境与依赖

- **MATLAB**：已在 Windows（`PCWIN64`）下的 MATLAB R2025b Update 5（`25.2.0.3177638`）实测通过。
- **Statistics and Machine Learning Toolbox**：局部函数 `levy` 中的 `random('Normal', ...)`（当前 [algorithms/ALDPGA.m](algorithms/ALDPGA.m) 第 506–507 行；原公开提交 `059b945` 第 497–498 行）依赖该工具箱。

### 实测环境与验证状态

- **MATLAB R2025b Update 5 交互式会话（`PCWIN64`）**：**通过**（`tests/verify_aldpga.m` 全部断言通过；`demo.m` 耗时 `0.0402 s`，`Fbest = 1.00000000004` 且重算差值为 `0`；独立 `initialization.m` 在标量与行向量边界下均与原 KOA 实现逐位一致且随机流状态一致；提交 `1e7e9bb` 与 `e43de23` 在 `rng(42, 'twister')` 下的 `Fbest`、`Xbest`、`CNVG` 及结束随机流状态完全一致）。
- **本机批处理模式（`matlab -batch`）**：在 MATLAB 启动阶段超时，未进入 `tests/verify_aldpga.m`（状态：**批处理未运行**）。

## 快速开始

在 MATLAB 中切换到仓库根目录后依次运行：

```matlab
setup
demo
```

运行完整第一阶段验收脚本（日志输出至 `outputs/verify_aldpga_log.txt`，已由 `.gitignore` 忽略）：

```matlab
run(fullfile('tests', 'verify_aldpga.m'))
```

### 最小验收输入配置

`demo.m` 与 `tests/verify_aldpga.m` 均固定随机种子 `rng(42, 'twister')`，测试目标函数 $f(x) = 1 + \sum_{i=1}^{10} x_i^2$，参数为种群规模 `N = 30`、维度 `dim = 10`、迭代次数 `T = 50`、边界 `[-5, 5]`。

## 主函数接口与输出位置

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

所有本地运行日志与临时输出统一写入 `outputs/` 目录（本地自动创建，不纳入 Git 跟踪）。

## 复现材料发布进度

- **第一阶段（当前）**：核心 `ALDPGA.m`（保留原数值逻辑）、独立 `initialization.m`、`setup.m`、`demo.m`、验收脚本、中英文文档、引用与许可文件。
- **第二阶段（计划中）**：CEC2017/2020/2022 主实验、9 个对比算法、统计检验（Wilcoxon/Friedman 与数量级对比）、3 个工程优化问题及轻量汇总 CSV。
- **消融实验**：当前暂留本地，待核清变体映射与两套表格差异后再决定公开范围。

## 已知数值说明（按公开版原样保留）

为忠实归档论文对应版本（`059b945`），第一阶段保留原可执行数值逻辑，以下两项边界行为仅作记录，暂未修改：

1. **曲率计算中的零分母风险**：`algorithms/ALDPGA.m` 第 139 行（公开版 `059b945` 第 111 行）计算 `mean(fitness_s)/Fbest + epsilon`。当 `Fbest == 0` 时，除法在加 `epsilon` 之前执行，会使 `Curvaure` 产生 `NaN`/`Inf`（恒零目标函数实测 5/5 代 `Curvaure` 均为 `NaN`，因边界截断与贪心选择，`Fbest`/`Xbest`/`CNVG` 表面仍保持有限）。
2. **`levy` 调用前的 `beta` 变量复用**：`beta` 初始按维度设为 `1.5`、`1.7` 或 `1.9`，但光照区有丝分裂分支（第 236 行；公开版第 215 行）和细胞伸长分支（第 408 行；公开版第 397 行）会将其覆写为 $\pm 1$。第 380 行（公开版第 368 行）传入三个实参调用 `levy(N, dim, beta)`，`nargin < 3` 不成立，不会使用默认值 `1.2`；当传入 $\beta = -1$ 时，`gamma(0)` 会导致 `sigma_u = NaN` 且 `Step` 出现非有限值（最小 50 代插桩实测 26 次 `levy` 调用中有 20 次传入 `-1` 并产生 `NaN`，同时 `CNVG` 仍保持有限）。

若后续修正上述数值逻辑，将单独标记版本号并与当前归档基线做对照测试。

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

本仓库中由 Yuhang Xie 独立编写的源码与文档采用 **MIT License**（`Copyright (c) 2025-2026 Yuhang Xie`），详见 [LICENSE](LICENSE)。第三方依赖与来源边界详见 [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)。
