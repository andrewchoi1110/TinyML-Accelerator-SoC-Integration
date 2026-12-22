# TinyML Accelerator SoC

A TinyML dot-product accelerator in Verilog, integrated with an ARM processor through a custom Wishbone bus and a two-phase clock management unit. The design runs end to end in simulation, synthesizes in a 45 nm standard-cell library and goes through placement and routing in Cadence Innovus.

Built for Lab 3 of VLSI I at UT Austin.

## Overview

The project has two parts.

**Part A: TinyML accelerator.** A memory-mapped peripheral computes signed 8-bit dot products of 1 to 4 words (4 to 16 elements). A processor writes activation and weight words into FIFOs, issues a command, and reads back a 32-bit result.

**Part B: System integration.** The accelerator joins an ARM core and memory through a Wishbone master, a Wishbone slave and a clock management unit (CMU). The ARM talks to TinyML with ordinary `LDR` and `STR` instructions to addresses `0x10000` through `0x10004`.

```
          phi1/phi2                 clk_o
   +------------------- CMU ---------------------+
   |                     ^                       |
   v                     | interrupt             v
+-----+   ARM bus   +--------+  Wishbone  +-------+      +--------+
| ARM | <---------> | Master | <--------> | Slave | ---> | Memory |
+-----+             +--------+            +-------+      +--------+
                                              |
                                              +--------> +--------+
                                                         | TinyML |
                                                         +--------+
```

## Part A: TinyML

### How it works

Each 32-bit word holds four signed 8-bit elements. A vector of length *i* words holds `4i` elements, and TinyML computes

```
MAC(A, W) = a0*w0 + a1*w1 + ... + a(4i-1)*w(4i-1)
```

The MAC processes one activation word and one weight word per cycle: four 8x8 signed multiplies, summed into a 32-bit accumulator. A length-3 vector takes 3 compute cycles and 12 multiplies.

### Modules

| File | Module | Role |
|---|---|---|
| `tinyml.sv` | `tinyml` | Top level. Connects the decoder, FIFOs, MAC and control |
| `fifo.v` | `fifo` | 4-entry x 32-bit circular FIFO with a 3-bit count. Used three times: activation, weight and result |
| `mac.v` | `mac` | 4-lane signed 8x8 multiply with a 32-bit accumulator |
| `decoder.v` | `decoder` | Combinational APB-style address decode and read mux |
| `control.v` | `control` | FSM (IDLE, LOAD, COMPUTE, DONE) with a one-entry command buffer |

### Register map

| `PADDR[2:0]` | Register | Access | Function |
|---|---|---|---|
| 0 | A_DATA | Write | Push a word into the activation FIFO |
| 1 | W_DATA | Write | Push a word into the weight FIFO |
| 2 | COMMAND | Write | Start a dot product. Bits [1:0] = vector length in words minus 1 |
| 3 | STATUS | Read | `{29'b0, result_full, result_empty, busy}` |
| 4 | RESULT | Read | Return the oldest result and pop it |

### Ports

| Port | Dir | Width | Description |
|---|---|---|---|
| `PCLK` | in | 1 | Clock |
| `CLEAR_B` | in | 1 | Active-low synchronous reset |
| `PSEL` | in | 1 | Select |
| `PWRITE` | in | 1 | 1 = write, 0 = read |
| `PADDR` | in | 26 | Address (bits [2:0] decoded) |
| `PWDATA` | in | 32 | Write data |
| `PRDATA` | out | 32 | Read data |
| `tinyml_afull` | out | 1 | Activation FIFO full |
| `tinyml_wfull` | out | 1 | Weight FIFO full |

## Part B: System integration

### Modules

| File | Module | Role |
|---|---|---|
| `cmu.v` | `cmu` | Generates the ARM's two-phase non-overlapping clocks (`phi1`, `phi2`) from `clk`, sequences the ARM reset, and freezes the ARM on a FIFO-full interrupt |
| `w_master.v` | `w_master` | Detects each new ARM access and turns it into a Wishbone transaction (`cyc`, `stb`, `ack`) |
| `w_slave.v` | `w_slave` | Decodes the address and routes each access to memory or TinyML |
| `main.v` | `TOP` | Simulation top: clock, resets, wiring, PRDATA tristate and gated interrupt |
| `TOP.v` | `TOP` | Synthesis top: master, slave, CMU and TinyML only, with the ARM and memory buses as ports |

`main.v` and `TOP.v` both define a module named `TOP`. Compile `main.v` for simulation and `TOP.v` for synthesis, never both together.

### Address map

| Address | Target |
|---|---|
| `0x0000000` to `0x000FFFF` | Memory (program and data) |
| `0x0010000` to `0x0010004` | TinyML registers |

### Key design points

- **Clocking.** One ARM cycle equals 4 `clk` cycles: `phi1` high, gap, `phi2` high, gap. The Wishbone modules and TinyML run on `clk_o`, which keeps running while the ARM is frozen.
- **Master.** The ARM has no request strobe, so the master stores the last address and read/write state it served and starts a transaction whenever they change. Each transaction takes 2 clock cycles, inside one ARM cycle.
- **Shared bus.** Memory, the slave and TinyML share one data bus through tristate drivers. TinyML drives `PRDATA` only during a TinyML read.
- **Interrupt.** Each interrupt bit fires only when the ARM writes to a FIFO's address while the FIFO is full. A full FIFO alone does not freeze the ARM, since the ARM must still issue the command to drain it.
- **Resets.** All resets are synchronous. TinyML gets its own reset, released separately from the system `clear`.

## Simulation

Tools: Synopsys VCS T-2022.06 and DVE.

### Part A

```
vcs -full64 -sverilog -f cmd_fl -debug
./simv -gui &
```

`cmd_fl` lists `fifo.v`, `mac.v`, `decoder.v`, `control.v`, `tinyml.sv` and one of the provided testbenches (`tinyml_test1.sv` or `tinyml_test2.sv`, not included here).

### Part B

From the ARM `rtl/` directory, with the design files added to the `master` file list:

```
vcs -full64 -sverilog -f master -debug
printf "dump -file waves.vpd -type VPD\ndump -add TOP -depth 0\nrun\nquit\n" | ./simv > run.log
tail -12 regsFile.txt
dve -vpd waves.vpd &
```

The ARM core RTL, memory model and cell models come from the course and are not included in this repository.

### Test program

`my_test` follows the lab's pseudo-assembly: it writes three activation and three weight words, issues commands for a 2-word and a 1-word dot product back to back, polls STATUS, and reads both results.

```
perl asm_arm my_test > mem.data
```

Expected final registers, all matched in simulation:

| Register | Value | Meaning |
|---|---|---|
| R0 | `0x00000002` | Final STATUS: result FIFO empty, idle |
| R1 | `0x00003F4C` | 2-word dot product (16204) |
| R2 | `0xFFFFFFB1` | 1-word dot product (-79) |

## Synthesis

Synopsys Design Compiler with the `gscl45nm` library. Area is in library units.

### Part A (TinyML)

| Run | Constraint | Area | Critical path |
|---|---|---|---|
| Default | 2000 ns clock | 12,849 | 4.47 ns |
| Area-optimized | `max_area` 12,800 | 12,688 | about 4.47 ns |
| Timing-optimized | 2.3 ns clock | about 15,100 | 2.24 ns (MET) |

### Part B (master, slave, CMU and TinyML)

| Clock period | Area | Result |
|---|---|---|
| 2000 ns | 16,053 | MET, 4.27 ns arrival |
| 2.3 ns | 18,223 | MET |
| 2.25 ns | 18,447 | MET (smallest period found) |
| 2.2 ns | 18,456 | VIOLATED by 0.02 ns |

The critical path in every run is the MAC's adder carry chain into `acc_reg[31]` and the result FIFO.

Scripts: `synth.tcl` (Part A runs and clock sweep) and `sweep_b.tcl` (Part B clock sweep). Run them at the `design_vision>` or `dc_shell>` prompt with `source`.

## Place and route

Cadence Innovus 17.1. The Part B synthesized netlist (saved with "save all designs in hierarchy") imports with `gscl45nm.lef` and `apr45nm.v`, with `TOP` as the top cell, then goes through floorplan, placement and routing.

## Known limitations

- **Full-FIFO deadlock.** If the ARM fills an input FIFO to all 4 entries before issuing a command, the interrupt freezes the ARM while it still holds the write, and nothing drains the FIFO. Issue a command before a FIFO fills.
- **Command buffer depth.** The control FSM buffers one pending command. A third command written before the first reaches DONE gets dropped.
- **Repeated accesses.** The master detects new accesses by change, so two identical back-to-back accesses count as one.
- **Memory writes.** The slave never asserts the memory write enable. The test programs only write to TinyML.

