# Architecture Notes

## System Story

`RISC-V32-CPU-FPGA` presents the final hardware work as an end-to-end CPU system rather than a collection of isolated lab tasks.

The intended reading path is:

1. `rtl/custom_cpu/riscv32/` - main RISC-V32 CPU implementation.
2. `sim/custom_cpu/` - simulation harness and golden-model comparison.
3. `benchmarks/` - functional and performance workloads.
4. `fpga/` - FPGA role wrappers and Vivado flow integration.

## Main CPU Components

| Area | Path | Purpose |
| --- | --- | --- |
| Top-level CPU | `rtl/custom_cpu/riscv32/custom_cpu.v` | External instruction/data channels, state machine, performance counters and retire trace |
| Fetch | `rtl/custom_cpu/riscv32/IFU.v` | Program-counter and instruction-fetch related logic |
| Decode | `rtl/custom_cpu/riscv32/IDU.v` | Instruction decoding and operand preparation |
| Execute | `rtl/custom_cpu/riscv32/EXU.v` | ALU and branch/address calculation |
| Memory | `rtl/custom_cpu/riscv32/MEMU.v` | Load/store and memory channel interaction |
| Write-back | `rtl/custom_cpu/riscv32/WBU.v` | Register write-back and retire information |
| Control | `rtl/custom_cpu/riscv32/CU.v` | Pipeline/control coordination |
| Hazards | `rtl/custom_cpu/riscv32/Datahzard_detector.v` | Data hazard handling support |

## Verification Flow

The simulation tree keeps multiple layers of verification material:

- unit-style checks for basic modules such as ALU and register file,
- custom CPU test tops and simulation entry points,
- shared memory/UART simulation components,
- RISC-V32 golden references for comparison,
- workload integration fragments for functional tests.

## FPGA Flow

The `fpga/` tree keeps source-level integration scripts and wrappers only. Generated hardware build products were removed so the repository stays reviewable and suitable for public display.

Key retained assets:

- role wrappers for different hardware modules,
- Vivado role-flow scripts,
- project setup Tcl files,
- custom CPU role integration entry points.

## Public Packaging Decisions

Excluded content:

- generated build directories,
- prebuilt binaries and ELF outputs,
- FPGA DCP / bitstream artifacts,
- stale backup files,
- course-repository branch clutter.

Preserved content:

- implementation RTL,
- simulation source,
- FPGA automation source,
- benchmark source,
- host/build helper code.
