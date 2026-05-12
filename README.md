# RISC-V32-CPU-FPGA

RISC-V32-CPU-FPGA contains a Verilog implementation of a 32-bit RISC-V CPU, supporting simulation testbenches, FPGA integration scripts, and benchmark workloads. The repository is organized around the RTL, verification harnesses, Vivado flow files, and software tests needed to inspect or rebuild the CPU design.

## Repository Layout

```text
RISC-V32-CPU-FPGA/
|-- rtl/                 # Verilog RTL sources for hardware modules and CPUs
|   |-- alu/             # ALU implementation
|   |-- reg_file/        # Register file implementation
|   |-- shifter/         # Shifter implementation
|   |-- simple_cpu/      # Simple CPU baseline
|   `-- custom_cpu/
|       |-- riscv32/     # Main RISC-V32 CPU pipeline/control implementation
|       |-- cache/       # I-cache/D-cache related modules
|       `-- dma/         # DMA engine modules
|-- sim/                 # Testbenches, golden references, and simulation helpers
|-- fpga/                # FPGA role wrappers and Vivado Tcl flow scripts
|-- benchmarks/          # Functional tests, CoreMark, and Dhrystone workloads
|-- tools/               # Shared Makefile fragments and build configuration
|-- config/              # Configuration files used by the original flow
`-- docs/                # Notes and preserved project context
```

## RTL Design

The main CPU implementation is under `rtl/custom_cpu/riscv32/`.

| Module | Purpose |
| --- | --- |
| `custom_cpu.v` | Top-level CPU module and external instruction/data interfaces |
| `IFU.v` | Instruction fetch unit |
| `IDU.v` | Instruction decode and register read logic |
| `EXU.v` | Execute-stage datapath and ALU-side logic |
| `MEMU.v` | Memory access stage |
| `WBU.v` | Write-back stage |
| `CU.v` | Control coordination |
| `Datahzard_detector.v` | Data hazard detection logic |

The top-level CPU exposes instruction request/response signals, data memory request/response signals, performance counters, and instruction retirement trace outputs for simulation and checking.

Additional RTL directories provide reusable or optional building blocks:

- `rtl/alu/`, `rtl/reg_file/`, and `rtl/shifter/` contain module-level hardware blocks.
- `rtl/simple_cpu/` contains a simpler CPU implementation used as a baseline in the repository.
- `rtl/custom_cpu/cache/` contains cache data/tag array and top-level cache modules.
- `rtl/custom_cpu/dma/` contains the DMA engine and FIFO modules.
- `rtl/custom_cpu/arch_options.tcl` records architectural switches such as CPU frequency, cache enable flags, and DMA enable flags.

## Simulation and Verification

Simulation files are organized under `sim/`.

- `sim/alu/` and `sim/reg_file/` provide module-level tests and reference models.
- `sim/custom_cpu/common/` provides shared simulation components, including AXI RAM, FIFO, UART simulation, and pseudo-random utilities.
- `sim/custom_cpu/multi_cycle/` contains the multi-cycle CPU simulation harness and golden CPU reference files.
- `sim/custom_cpu/turbo/` contains a separate custom CPU simulation harness.
- `sim/custom_cpu_emu/sim.mk` collects RTL sources, wrapper sources, cache/DMA sources, and simulator flags for the emulation-oriented flow.
- `sim/workload/` contains workload integration fragments used by simulation targets.

The verification structure combines directed module tests, CPU test tops, memory models, UART simulation, and golden-model comparison files. Generated waveforms, prebuilt binaries, and other build outputs are not tracked.

## FPGA Flow

FPGA-related files are organized under `fpga/`.

- `fpga/wrapper/` contains role wrappers for ALU, register file, simple CPU, custom CPU, emulation, and example flows.
- `fpga/sources/hdl/custom_role.v` is the hardware integration entry used by the FPGA role flow.
- `fpga/project_scripts/` contains project setup Tcl scripts.
- `fpga/scripts/flow/role/` contains Vivado Tcl stages for synthesis, optimization, placement, and routing.
- `tools/build_scripts/fpga.mk` defines Make targets for project generation, synthesis, bitstream generation, and checkpoint-related Vivado actions.

Generated Vivado projects, checkpoints, HDF files, and bitstreams are excluded from version control.

## Benchmarks and Workloads

Benchmark code is organized under `benchmarks/`.

- `benchmarks/simple_test/` contains functional tests and RISC-V32 assembly/disassembly sources.
- `benchmarks/perf_test/coremark/` contains CoreMark sources and build files.
- `benchmarks/perf_test/dhrystone/` contains Dhrystone sources and build files.
- `benchmarks/perf_test/common/` and `benchmarks/perf_test/include/` provide startup code and lightweight runtime support.

These workloads are source inputs for correctness and performance-oriented CPU experiments. Generated ELF files, disassembly outputs, and other binary artifacts are intentionally left out of the repository.

## Environment Notes

The preserved flow assumes the hardware-lab toolchain used by the original project. Depending on the target, expected tools include:

- Verilog/SystemVerilog simulation tools such as Icarus Verilog or Verilator-compatible flows,
- Vivado or compatible Xilinx FPGA tooling,
- a RISC-V cross compiler for benchmark and workload builds,
- GNU Make and the shared fragments under `tools/build_scripts/`.

Start from the relevant flow files before running commands:

```text
tools/build_scripts/
sim/
fpga/project_scripts/
benchmarks/
```

Some Make fragments reference environment-specific tools and paths from the original lab environment, so local users may need to adapt toolchain paths before rebuilding simulations or FPGA artifacts.
