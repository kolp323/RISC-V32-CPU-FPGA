# RISC-V32-CPU-FPGA

RISC-V32-CPU-FPGA is a portfolio-oriented hardware system project built around a custom RISC-V32 CPU, Verilog RTL implementation, simulation testbenches, FPGA integration scripts, and benchmark workloads.

本项目由计算机组成原理实验代码重新整理而来，保留了具有展示价值的 CPU RTL、仿真验证、FPGA 工程脚本和性能测试工作负载，并将原本分散的课程实验结构重整为一个完整的 RISC-V32 CPU / FPGA 系统项目。

## Project Highlights

- **Custom RISC-V32 CPU RTL**: implements the main CPU datapath and control modules with `IFU`, `IDU`, `EXU`, `MEMU`, `WBU`, `CU`, hazard detection, cache-related modules, and DMA support.
- **Progressive hardware components**: keeps reusable ALU, register file, shifter, simple CPU, custom CPU, cache, DMA and integration modules as a coherent hardware source tree.
- **Simulation and golden-model verification**: includes Verilog testbenches, simulation utilities, memory models, UART simulation and golden CPU references for functional checking.
- **FPGA-oriented integration**: preserves role wrappers and Vivado Tcl flow scripts used to package and run the CPU design in an FPGA project workflow.
- **Benchmark-driven validation**: keeps functional tests plus CoreMark and Dhrystone workloads for CPU correctness and performance-oriented evaluation.

## Repository Layout

```text
RISC-V32-CPU-FPGA/
├── rtl/                 # Verilog RTL sources for hardware modules and custom CPUs
│   ├── alu/
│   ├── reg_file/
│   ├── shifter/
│   └── custom_cpu/
│       ├── riscv32/     # Main RISC-V32 CPU implementation
│       ├── cache/
│       └── dma/
├── sim/                 # Testbenches, golden references and simulation helpers
├── fpga/                # FPGA role wrappers and Vivado Tcl flow scripts
├── benchmarks/          # Functional tests, CoreMark and Dhrystone workloads
├── tools/               # Host-side utilities and shared build fragments
├── config/              # Lab / emulation configuration preserved for context
└── docs/                # Portfolio documentation and architecture notes
```

## Core RTL

The main RISC-V32 CPU implementation is located in:

```text
rtl/custom_cpu/riscv32/
```

Key modules include:

| Module | Role |
| --- | --- |
| `custom_cpu.v` | Top-level CPU module and memory/request interface |
| `IFU.v` | Instruction fetch unit |
| `IDU.v` | Instruction decode and register read logic |
| `EXU.v` | Execute stage and ALU-related datapath |
| `MEMU.v` | Memory access stage |
| `WBU.v` | Write-back stage |
| `CU.v` | Control coordination |
| `Datahzard_detector.v` | Data hazard detection logic |

The CPU interface includes instruction request/response channels, memory request/response channels, performance counters and an instruction retirement trace output for simulation and verification.

## Verification and Simulation

Simulation-related files are organized under:

```text
sim/
```

Important parts include:

- `sim/custom_cpu/`: custom CPU testbenches and simulation entry points.
- `sim/custom_cpu/common/`: AXI RAM, FIFO, UART simulation and shared utilities.
- `sim/custom_cpu/multi_cycle/`: multi-cycle CPU simulation harness.
- `sim/custom_cpu/turbo/`: optimized CPU simulation harness.
- `sim/alu/`, `sim/reg_file/`: module-level validation for foundational hardware blocks.
- `sim/workload/`: workload integration fragments for simulation.

## FPGA Flow

FPGA-related files are organized under:

```text
fpga/
```

The public project keeps:

- role wrappers for ALU, register file, simple CPU, custom CPU and emulation flows,
- Vivado Tcl scripts for synthesis, optimization, placement and routing,
- project setup scripts used by the original FPGA workflow,
- `custom_role.v` as a hardware integration entry.

Generated DCP/bitstream artifacts are intentionally excluded from this public repository.

## Benchmarks and Tests

Benchmark and workload code is organized under:

```text
benchmarks/
```

Included workloads:

- `simple_test`: functional tests and assembly/disassembly sources,
- `perf_test/coremark`: CoreMark benchmark source,
- `perf_test/dhrystone`: Dhrystone benchmark source,
- shared start files and lightweight runtime support for RISC-V32 experiments.

Prebuilt binaries and generated ELF outputs are excluded; the repository focuses on source-level reproducibility and code review.

## Build Notes

This repository is a cleaned portfolio version of a course hardware project. The preserved build fragments assume a course-provided environment with hardware simulation tools, FPGA tooling and cross-compilers.

Typical dependencies may include:

- Verilog/SystemVerilog simulation tools,
- Vivado or compatible FPGA tooling,
- RISC-V cross compilation toolchains,
- Make-based build scripts from `tools/build_scripts/`.

Exact commands depend on the target flow. Start by reading:

```text
tools/build_scripts/
fpga/project_scripts/
sim/custom_cpu/
benchmarks/
```

## What Was Repackaged

This public repository is not a raw course dump. It was reorganized from a larger lab repository into a single portfolio-style system project:

- preserved source code with architectural value,
- flattened the presentation around the final RISC-V32 CPU system,
- removed generated build artifacts, binary outputs, stale backups and oversized FPGA artifacts,
- kept supporting simulation, FPGA and benchmark code so the project still reads as an end-to-end system.

## Project Value

This project demonstrates:

- CPU datapath and control design,
- RISC-V32 instruction-level implementation,
- Verilog RTL engineering,
- simulation and golden-model verification,
- FPGA project integration,
- benchmark-based CPU validation,
- organizing a multi-stage hardware lab into a coherent engineering portfolio project.
