# 8-bit Multi-Cycle CPU

An 8-bit multi-cycle Harvard CPU written in SystemVerilog and implemented on an Artix-7 FPGA (`xc7a35tcpg236-1`) using Vivado 2026.1. Started as a schematic prototype in Logisim (included under `prototype/`) and was rewritten into synthesizable RTL with a self-checking testbench and 200 MHz timing closure.

## Architecture

- 8-bit datapath with 16-bit fixed-width instructions
- 4 general-purpose registers (`R0`-`R3`) with 2 combinational read ports and 1 clocked write port
- 8-bit ALU supporting arithmetic, bitwise, and shift operations with `Z`, `C`, `N`, `V` status flags
- 6-state control FSM (`ST_FETCH`, `ST_DECODE`, `ST_EXECUTE`, `ST_MEM`, `ST_WB`, `ST_HALT`) written as a 2-block sequential/combinational FSM
- 256x16-bit program memory (`prog_mem.sv`) with an external write port for loading test programs
- 256x8-bit synchronous data RAM (`data_ram.sv`), inferred as a half Block RAM tile (`RAMB18E1`)

## Instruction Format & ISA

```text
15      12 11  10 9   8 7             0
+---------+------+-----+--------------+
| opcode  |  rd  |  rs |  imm / addr  |
+---------+------+-----+--------------+
```

| Type | Instructions | Cycles | Notes |
| :--- | :--- | :---: | :--- |
| Control | `NOP`, `HALT` | 2 | `HALT` locks FSM in `ST_HALT` and holds `PC` |
| Data Move | `LDI`, `MOV` | 4 | Immediate load into `rd` or register copy |
| ALU / Shift | `ADD`, `SUB`, `AND`, `OR`, `XOR`, `NOT`, `SHL`, `SHR` | 4 | Updates `Z/C/N/V` flags on writeback |
| Memory | `STORE`, `LOAD` | 4 / 5 | Synchronous RAM access (`ST_MEM` -> `ST_WB`) |
| Branch | `JMP`, `JZ` | 3 | Unconditional jump and jump-if-zero (`flag_z`) |

## Files

- `rtl/` - `cpu_pkg.sv`, `alu_8bit.sv`, `reg_file.sv`, `flags_reg.sv`, `pc_8bit.sv`, `prog_mem.sv`, `data_ram.sv`, `control_unit.sv`, `cpu_core.sv`
- `tb/` - `tb_alu.sv` (ALU unit bench) and `tb_cpu_core.sv` (top-level bench)
- `constraints/` - `top.xdc` (200 MHz / 5.0 ns clock constraint)
- `docs/` - `sim_waveform.png`, `timing_summary.png`
- `prototype/` - original Logisim circuit file

## Verification

Simulated in Vivado XSIM:

- `tb_alu.sv`: 15/15 directed tests passing across all ALU ops and flag conditions.
- `tb_cpu_core.sv`: 105/105 tests passing (`0 FAILED`):
  - Directed tests for all 16 opcodes, arithmetic flag edge cases (`0x80 + 0x80` overflow/carry/zero, `0x03 - 0x05` borrow/negative), synchronous RAM `STORE`/`LOAD`, and a countdown sum loop (`5+4+3+2+1 = 0x0F`) exercising `JZ` and `JMP`.
  - 100 randomized ALU programs checked against a reference model in the testbench.
  - Clock-edge assertions verifying the FSM stays within valid state encodings and `PC` does not advance after `HALT`.

Waveform from Test 4 (countdown loop + RAM write/readback):

![Simulation Waveform](docs/sim_waveform.png)

## Implementation & Timing Closure (Artix-7 `xc7a35tcpg236-1`)

With a 200 MHz (`5.0 ns`) clock constraint in `constraints/top.xdc`, the first implementation pass missed setup timing by `-0.357 ns` across 14 endpoints. The worst path was a 7-logic-level combinational chain from `u_prog_mem/instr_reg[9]` through the register-file read mux, ALU carry chain, and writeback mux into `u_reg_file/regs_reg[2][4]` (`5.256 ns` data path delay).

Because the FSM already separates `ST_DECODE`, `ST_EXECUTE`, and `ST_WB` onto different clock cycles, adding inter-stage registers (`alu_a_q`, `alu_b_q`, `alu_result_q`, and registered ALU flags) in `cpu_core.sv` broke that path into three shorter hops without adding any clock cycles per instruction.

| Metric | v1 (Baseline) | v2 (Pipelined Datapath) |
| :--- | :---: | :---: |
| Target Clock | 200 MHz (5.0 ns) | 200 MHz (5.0 ns) |
| WNS | -0.357 ns (14 failing) | +0.365 ns (0 failing) |
| WHS | +0.090 ns (0 failing) | +0.146 ns (0 failing) |
| Fmax | 186.7 MHz | 215.7 MHz |
| Slice LUTs | 232 (144 logic + 88 LUTRAM) | 219 (131 logic + 88 LUTRAM) |
| Flip-Flops | 76 | 103 |
| Block RAM | 0.50 (RAMB18E1) | 0.50 (RAMB18E1) |

![Timing Summary](docs/timing_summary.png)

## Running in Vivado

1. Create an RTL project targeting `xc7a35tcpg236-1` and add everything in `rtl/` (`cpu_core` as top).
2. Add `constraints/top.xdc` under Constraints and `tb/tb_cpu_core.sv` under Simulation Sources (`tb_cpu_core` as sim top).
3. Run Behavioral Simulation and execute `run all` in the Tcl Console to run the full 105-test suite.
4. Run Synthesis and Implementation to inspect the timing and utilization reports.