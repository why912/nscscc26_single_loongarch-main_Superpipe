# Third-Party Notices

This project directory is based on the official ThinPad/Vivado competition template structure and includes or references the following external material:

- `thinpad_top.srcs/sim_1/new/28F640P30.v`
  Source notice in file indicates it is a Numonyx flash behavioral model.
- `thinpad_top.srcs/sim_1/new/sram_model.v`
  Source notice in file indicates it is an Alliance asynchronous SRAM behavioral model.
- `thinpad_top.srcs/sources_1/new/async.v`
  UART async RX/TX support module carried by the original template.
- `thinpad_top.srcs/sources_1/ip/pll_example/pll_example.xci`
  Xilinx Vivado clocking IP project artifact.

Reference repositories present elsewhere in the workspace were used only for comparison and implementation study during development, and are not intended to be bundled into the final submission package:

- `NSCSCC2025_LoongArch-main`
- `nscscc24_single_loongarch-main`
- `remote_fpga_template-V2025.01`

Final submission should be restricted to the cleaned main project directory to reduce duplicate-code risk and avoid packaging unrelated reference material.
