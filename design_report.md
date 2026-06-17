# Design Report

## 1. Project Scope

This project targets the 2026 NSCSCC LoongArch individual CPU competition template based on the ThinPad board and Vivado 2019.2 project flow.

The current mainline goal is:

- keep a clean, self-contained submission directory
- reduce duplicated constants and scattered platform assumptions
- keep the top-level Vivado project runnable on the original board template
- provide a stable verification entry for the sample SRAM program

## 2. Top-Level Architecture

The top level is [`thinpad_top.srcs/sources_1/new/thinpad_top.v`](./thinpad_top.srcs/sources_1/new/thinpad_top.v).

Main blocks:

- `mycpu_top`: single-issue control-core style CPU with instruction fetch, integer execution, load/store, CSR, exception, timer, and LL/SC support
- `interconnect`: routes class-SRAM requests to BaseRAM, ExtRAM, and UART
- `sram_ctrl`: converts class-SRAM handshake into asynchronous SRAM timing behavior
- `uart_ctrl`: memory-mapped UART backed by the provided async RX/TX modules

## 3. Address Map

- BaseRAM: `0x8000_0000` - `0x803f_ffff`
- ExtRAM: `0x8040_0000` - `0x807f_ffff`
- UART data: `0xbfd0_03f8`
- UART status: `0xbfd0_03fc`

These constants are centralized in [`thinpad_top.srcs/sources_1/new/cpu_defs.vh`](./thinpad_top.srcs/sources_1/new/cpu_defs.vh).

## 4. Key Cleanups

- Centralized reset/address/CSR/exception constants into `cpu_defs.vh`
- Fixed `interconnect` handshake sequencing for UART and unmapped accesses so `addr_ok` and `data_ok` are no longer collapsed into the same cycle
- Added `pll_example_stub.v` so project parsing and lint do not fail on a missing generated stub file
- Converted the simulation testbench into a CPU-oriented regression entry instead of a generic template demo

## 5. Verification Strategy

Simulation entry:

- [`thinpad_top.srcs/sim_1/new/tb.sv`](./thinpad_top.srcs/sim_1/new/tb.sv)

Default regression:

- load `asm/user-sample.bin`
- run after reset on the 50 MHz clock model
- monitor ExtRAM writes
- check the first 8 words at `0x8040_0000` for the Fibonacci sequence:
  `2, 3, 5, 8, 13, 21, 34, 55`
- use reset entry `0x8000_0000`, matching the current CPU reset PC and asm link address

Current environment limitations:

- no `vivado`
- no `verilator`
- no `iverilog`
- no `loongarch32r-linux-gnusf-gcc`

So the final Vivado 2019.2 synthesis/implementation result still needs to be confirmed on a machine with the required tools installed.

## 6. Submission Boundary

To avoid duplicate-code risk, the intended submission should include only this project directory rather than the whole workspace containing multiple reference repositories.

Helper script:

- [`build_submission.ps1`](./build_submission.ps1)

## 7. Third-Party and Reference Usage

See [`THIRD_PARTY_NOTICES.md`](./THIRD_PARTY_NOTICES.md).
