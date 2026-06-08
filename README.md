[English](README_en.md) | [中文文档](README.md)

# RISC-V32-CPU-FPGA

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)

RISC-V32-CPU-FPGA 是一个基于 Verilog 实现的 32 位 RISC-V 处理器硬件项目，专为 FPGA 集成和全面仿真而设计。本项目提供了一个完整的硬件开发环境，包含 RTL 源码、验证测试平台、Vivado 集成脚本以及基准测试工作负载（如 CoreMark 和 Dhrystone）。

## 核心特性 (Features)

- **32位 RISC-V 架构**: 采用自定义流水线 CPU 设计，完整实现 RV32 指令集。
- **缓存与 DMA 引擎**: 集成指令/数据缓存 (I-Cache/D-Cache) 模块，以及支持高效内存访问的 DMA 引擎。
- **可扩展设计**: 提供基础/精简版 CPU 以及包含高级流水线级的完整自定义 CPU。
- **全面的验证环境**: 包含模块化测试平台 (Testbenches)、伪随机生成工具及参考金模型 (Golden Reference Models)。
- **FPGA 部署就绪**: 提供 Vivado Tcl 脚本和封装模块，可无缝进行 FPGA 综合、布局与布线。
- **内置基准测试**: 包含功能性测试与性能基准测试负载 (CoreMark, Dhrystone)。

## 项目结构 (Project Structure)

```text
RISC-V32-CPU-FPGA/
├── rtl/                 # 硬件模块与 CPU 的 Verilog RTL 源码
│   ├── alu/             # ALU 模块实现
│   ├── reg_file/        # 寄存器堆实现
│   ├── shifter/         # 移位器实现
│   ├── simple_cpu/      # 基础精简版 CPU
│   └── custom_cpu/      # 主要的自定义 CPU 设计
│       ├── riscv32/     # 核心流水线与控制逻辑
│       ├── cache/       # I-cache/D-cache 模块
│       └── dma/         # DMA 引擎模块
├── sim/                 # 测试平台、参考模型及仿真辅助工具
├── fpga/                # FPGA 封装与 Vivado Tcl 流程脚本
├── benchmarks/          # 功能测试、CoreMark 及 Dhrystone 工作负载
├── tools/               # 共享 Makefile 片段与构建配置
├── config/              # 构建流程的配置文件
└── docs/                # 设计笔记与架构文档
```

### RTL 核心模块概述

主要的自定义 CPU 实现位于 `rtl/custom_cpu/riscv32/`，按流水线级划分为以下模块：
- **`IFU.v`**: 取指单元 (Instruction Fetch Unit)
- **`IDU.v`**: 译码与寄存器读取单元 (Instruction Decode and Register Read)
- **`EXU.v`**: 执行单元与数据通路 (Execution and Datapath)
- **`MEMU.v`**: 访存单元 (Memory Access)
- **`WBU.v`**: 写回单元 (Write-back)
- **`CU.v`**: 控制单元 (Control Unit)
- **`Datahzard_detector.v`**: 数据冒险检测逻辑 (Data Hazard Detection)

## 快速开始 (Getting Started)

### 环境依赖 (Prerequisites)

在进行仿真、构建与部署前，请确保环境中已安装以下工具：
- **硬件仿真**: Icarus Verilog (`iverilog`) 或 Verilator。
- **FPGA 综合**: Xilinx Vivado。
- **软件构建**: RISC-V GNU 交叉编译工具链 (例如 `riscv64-unknown-elf-gcc`)。
- **构建系统**: GNU Make。

### 构建与运行 (Build & Run)

1. **克隆代码仓库**:
   ```bash
   git clone https://github.com/kolp323/RISC-V32-CPU-FPGA.git
   cd RISC-V32-CPU-FPGA
   ```

2. **编译基准测试负载**:
   进入 `benchmarks/` 目录编译测试用的可执行文件。
   ```bash
   cd benchmarks
   make
   ```

3. **运行仿真**:
   仿真流程由 `sim/` 目录下的 Makefile 管理。
   ```bash
   cd sim
   make run
   ```
   *(注：具体的 target 名称可能会依赖 `sim.mk` 中的配置，请根据所需的测试平台进行调整)*

4. **FPGA 综合与构建**:
   使用提供的构建脚本生成 Vivado 项目并生成比特流 (Bitstream)。
   ```bash
   make -f tools/build_scripts/fpga.mk project
   make -f tools/build_scripts/fpga.mk bitstream
   ```

## 测试指南 (Testing)

本项目的测试框架结合了针对性的模块级测试与完整的 CPU 顶层仿真验证：
- 模块测试（位于 `sim/alu/`, `sim/reg_file/`）用于独立验证各硬件模块的正确性。
- 多周期及自定义仿真环境（位于 `sim/custom_cpu/multi_cycle/`, `sim/custom_cpu/turbo/`）负责系统级验证，通过比对参考金模型来保证结果正确。
- 仿真环境中集成了 AXI RAM、FIFO 及 UART 模型，以尽可能贴近真实硬件的执行环境。

## 参与贡献 (Contributing)

欢迎提交代码改进！请遵循以下步骤：
1. Fork 本仓库。
2. 创建您的特性分支 (`git checkout -b feature/AmazingFeature`)。
3. 提交您的修改 (`git commit -m 'Add some AmazingFeature'`)。
4. 推送至该分支 (`git push origin feature/AmazingFeature`)。
5. 开启一个 Pull Request。

## 开源协议 (License)

本项目采用 MIT 开源许可协议 - 详情请参阅 [LICENSE](LICENSE) 文件。