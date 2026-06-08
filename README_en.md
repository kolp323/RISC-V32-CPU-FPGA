[中文文档](README.md) | [English](README_en.md)

# RISC-V32-CPU-FPGA

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)

RISC-V32-CPU-FPGA is a hardware implementation of a 32-bit RISC-V processor in Verilog, designed for FPGA integration and comprehensive simulation. It provides a full environment including RTL sources, verification harnesses, Vivado integration scripts, and benchmark workloads (such as CoreMark and Dhrystone).

## Features

- **32-bit RISC-V Architecture**: Implements the RV32 instruction set with a custom pipelined CPU design.
- **Cache & DMA Engines**: Includes integrated Instruction/Data cache modules and a DMA engine for efficient memory access.
- **Scalable Design**: Offers both a basic/simple CPU baseline and a full custom CPU with advanced pipeline stages.
- **Comprehensive Verification**: Contains modular testbenches, pseudo-random utilities, and golden reference models.
- **FPGA Ready**: Provides Vivado Tcl scripts and wrapper modules for seamless FPGA synthesis, placement, and routing.
- **Built-in Workloads**: Includes functional tests and performance benchmarks (CoreMark, Dhrystone).

## Project Structure

```text
RISC-V32-CPU-FPGA/
├── rtl/                 # Verilog RTL sources for hardware modules and CPUs
│   ├── alu/             # ALU implementation
│   ├── reg_file/        # Register file implementation
│   ├── shifter/         # Shifter implementation
│   ├── simple_cpu/      # Simple CPU baseline
│   └── custom_cpu/      # Main custom CPU design
│       ├── riscv32/     # Core pipeline and control logic
│       ├── cache/       # I-cache/D-cache modules
│       └── dma/         # DMA engine modules
├── sim/                 # Testbenches, golden references, and simulation helpers
├── fpga/                # FPGA role wrappers and Vivado Tcl flow scripts
├── benchmarks/          # Functional tests, CoreMark, and Dhrystone workloads
├── tools/               # Shared Makefile fragments and build configuration
├── config/              # Configuration files for build flows
└── docs/                # Design notes and architectural documentation
```

### RTL Modules Overview

The main custom CPU implementation (`rtl/custom_cpu/riscv32/`) is structured into several pipeline stages:
- **`IFU.v`**: Instruction Fetch Unit
- **`IDU.v`**: Instruction Decode and Register Read
- **`EXU.v`**: Execution and Datapath
- **`MEMU.v`**: Memory Access
- **`WBU.v`**: Write-back
- **`CU.v`**: Control Unit
- **`Datahzard_detector.v`**: Data Hazard Detection

## Getting Started

### Prerequisites

To simulate, build, and deploy the design, ensure the following tools are installed in your environment:
- **Simulation**: Icarus Verilog (`iverilog`) or Verilator.
- **FPGA Synthesis**: Xilinx Vivado.
- **Software Build**: RISC-V GNU Toolchain (`riscv64-unknown-elf-gcc` or similar for RV32).
- **Build System**: GNU Make.

### Build and Run

1. **Clone the repository**:
   ```bash
   git clone https://github.com/kolp323/RISC-V32-CPU-FPGA.git
   cd RISC-V32-CPU-FPGA
   ```

2. **Compiling Benchmarks**:
   Navigate to the `benchmarks/` directory to compile test workloads.
   ```bash
   cd benchmarks
   make
   ```

3. **Running Simulations**:
   Simulation flows are managed within the `sim/` directory. Run Makefiles to execute specific test harnesses.
   ```bash
   cd sim
   make run
   ```
   *(Note: Specific target names depend on the `sim.mk` configuration, adjust according to the desired testbench.)*

4. **FPGA Synthesis**:
   Generate the Vivado project and build the bitstream using the provided build scripts.
   ```bash
   make -f tools/build_scripts/fpga.mk project
   make -f tools/build_scripts/fpga.mk bitstream
   ```

## Testing

The testing framework combines directed module-level tests and full CPU simulation tops.
- Module tests (`sim/alu/`, `sim/reg_file/`) verify individual hardware blocks.
- Multi-cycle and custom simulation harnesses (`sim/custom_cpu/multi_cycle/`, `sim/custom_cpu/turbo/`) perform system-level verification against expected golden models.
- Simulation integrates AXI RAM, FIFO, and UART models to closely match real-world execution.

## Contributing

Contributions are welcome! Please follow these steps:
1. Fork the repository.
2. Create your feature branch (`git checkout -b feature/AmazingFeature`).
3. Commit your changes (`git commit -m 'Add some AmazingFeature'`).
4. Push to the branch (`git push origin feature/AmazingFeature`).
5. Open a Pull Request.

## License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.