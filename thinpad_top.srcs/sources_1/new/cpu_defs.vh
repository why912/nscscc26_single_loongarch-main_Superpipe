`ifndef CPU_DEFS_VH
`define CPU_DEFS_VH

`define CPU_RESET_PC        32'h8000_0000

`define CPU_BASE_RAM_START  32'h8000_0000
`define CPU_BASE_RAM_END    32'h803f_ffff
`define CPU_EXT_RAM_START   32'h8040_0000
`define CPU_EXT_RAM_END     32'h807f_ffff
`define CPU_UART_DATA_ADDR  32'hbfd0_03f8
`define CPU_UART_STAT_ADDR  32'hbfd0_03fc

`define CSR_CRMD            14'h000
`define CSR_PRMD            14'h001
`define CSR_ECFG            14'h004
`define CSR_ESTAT           14'h005
`define CSR_ERA             14'h006
`define CSR_BADV            14'h007
`define CSR_EENTRY          14'h00c
`define CSR_CPUID           14'h020
`define CSR_SAVE0           14'h030
`define CSR_SAVE1           14'h031
`define CSR_SAVE2           14'h032
`define CSR_SAVE3           14'h033
`define CSR_TID             14'h040
`define CSR_TCFG            14'h041
`define CSR_TVAL            14'h042
`define CSR_TICLR           14'h044
`define CSR_LLBCTL          14'h060

`define ECODE_INT           6'h00
`define ECODE_ADEF          6'h08
`define ECODE_ALE           6'h09
`define ECODE_SYS           6'h0b
`define ECODE_BRK           6'h0c
`define ECODE_INE           6'h0d
`define ECODE_IPE           6'h0e

`endif
