# rv32i-core

A clean, minimal implementation of the **RISC-V RV32I** base integer instruction set. Built in Verilog-2001, this core features a fully synthesizable single-cycle datapath and is verified with a self-checking testbench suite.

## Features
- **Full RV32I Support**: Implements all 47 base integer instructions (R-type, I-type, Loads, Stores, Branches, Jumps, U-type, and System).
- **Single-Cycle Datapath**: One instruction retired per clock cycle using a classic five-stage decomposition (Fetch, Decode, Execute, Memory, Write-back) without pipeline registers.
- **MMIO Support**: Includes basic Memory-Mapped I/O for UART (TX) and GPIO (LEDs).

## Architecture
<img width="588" height="800" alt="arch" src="https://github.com/user-attachments/assets/f2eb9bc2-7a22-454e-9af4-e340c0e8b306" />
<img width="600" height="900" alt="diagram" src="https://github.com/user-attachments/assets/7ca2a0c8-23e1-43d9-91a4-8964586a7397" />

## Project Structure
- `rtl/`: Core Verilog source files (the CPU itself).
- `mem/`: Simulation memory models (ROM + RAM with MMIO).
- `tb/`: Self-checking testbenches (Icarus Verilog compatible).
- `sw/`: Bare-metal C firmware examples and linker scripts.
- `scripts/`: Python utility scripts (e.g., ELF to hex converter).

## Simulation

You can run the full test suite using **Icarus Verilog** (`iverilog`). The integration testbench runs three complete programs on the CPU, including a Fibonacci sequence calculator.

**Prerequisites:**
- [Icarus Verilog](http://iverilog.icarus.com/) (`iverilog` + `vvp`)

**Run the Tests:**
```bash
# Compile the core and testbench
iverilog -g2001 -Irtl -o build/tb_core.vvp tb/tb_rv32i_core.v rtl/*.v

# Run the simulation
vvp build/tb_core.vvp
```

You should see an output confirming all tests passed:
```text
=== Final: 5/5 passed ===
ALL INTEGRATION TESTS PASSED o/
```
*Note: Waveforms are automatically dumped to `waves.vcd` and can be viewed using [GTKWave](http://gtkwave.sourceforge.net/).*

## Running Custom C Code

If you want to write your own C code for the core, you'll need the [RISC-V GNU Toolchain](https://github.com/riscv-collab/riscv-gnu-toolchain). 

1. Compile your C code into an ELF binary using `riscv64-unknown-elf-gcc`.
2. Convert the ELF to a `$readmemh` compatible hex file using the provided Python script:
   ```bash
   python3 scripts/hex_gen.py sw/hello.elf firmware.hex
   ```
3. Update `mem/instr_mem.v` to point to your new `firmware.hex` and simulate!

## References

- [RISC-V Unprivileged ISA Specification](https://riscv.org/technical/specifications/)
- [HOLY_CORE_COURSE](https://github.com/0BAB1/HOLY_CORE_COURSE) - An excellent reference course for RV32I implementation that inspired much of this design.
- Digital Design and Computer Architecture, RISC-V Edition by Harris & Harris.

