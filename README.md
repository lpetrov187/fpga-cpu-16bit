# 16-bit FPGA CPU

A custom 16-bit CPU designed in Verilog and synthesized for Altera Cyclone FPGA boards (DE0 / DE0-CV). Built as a VLSI course project.

## Architecture

- **Data width:** 16 bits
- **Address space:** 64 locations (6-bit addressing)
- **Registers:** PC, SP, ACC, IR + general-purpose registers (A–E)
- **Addressing modes:** Direct and indirect
- **Instruction length:** 16-bit or 32-bit (variable)

### Instruction Set

| Opcode | Mnemonic | Description         |
|--------|----------|---------------------|
| 0000   | MOV      | Move / load value   |
| 0001   | ADD      | Addition            |
| 0010   | SUB      | Subtraction         |
| 0011   | MUL      | Multiplication      |
| 0100   | DIV      | Division            |
| 0111   | IN       | Read from input     |
| 1000   | OUT      | Write to output     |
| 1111   | STOP     | Halt execution      |

### ALU Operations

Addition, subtraction, multiplication, division, bitwise NOT, XOR, OR, AND.

## Project Structure

```
src/
├── simulation/
│   ├── modules/        # Behavioral models (ALU, register)
│   ├── top.sv          # UVM testbench
│   └── top.v           # Simulation top
└── synthesis/
    ├── modules/        # Synthesizable RTL (CPU, ALU, memory, clock divider, display)
    ├── DE0_TOP.v       # Board wrapper — Cyclone III (DE0)
    └── DE0_CV_TOP.v    # Board wrapper — Cyclone V (DE0-CV)
tooling/
├── config/
│   ├── boards/         # Board-specific constraints (.qdf, .sdc)
├── makefile            # Build system
└── mem_init.mif        # Memory initialization program
```

## On-Board I/O

| Resource          | Function                        |
|-------------------|---------------------------------|
| Switches (SW)     | CPU data input                  |
| LEDs              | CPU data output                 |
| 7-segment (HEX)   | PC and SP displayed in real-time|
| Buttons (KEY)     | Reset                           |

## Getting Started

### Requirements

- [Quartus II](https://www.intel.com/content/www/us/en/software/programmable/quartus-prime/overview.html) (tested with v13.0 / v13.1)
- [Questa / ModelSim](https://eda.sw.siemens.com/en-US/ic/questa/simulation/advanced-simulator/) for simulation
- GNU Make (included in `tooling/xpack/` for Windows)

### Simulate

```bash
make simul_all
```

To open the waveform GUI:

```bash
make simul_run_gui
```

### Synthesize & Program

```bash
make synth_all   # full flow: map → fit → assemble → STA
make synth_pgm   # program the FPGA
```

Target devices:
- **DE0** — `EP3C16F484C6` (Cyclone III)
- **DE0-CV** — `5CEBA4F23C7` (Cyclone V)

## Memory Initialization

The default program in `tooling/mem_init.mif` (starting at address 8) demonstrates IN, MOV, ADD, SUB, MUL, and OUT instructions, then halts.

## License

MIT
