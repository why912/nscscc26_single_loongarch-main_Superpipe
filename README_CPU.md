# 2026 CPU 项目说明

本目录是面向 2026 龙芯杯个人赛 LoongArch 方向整理后的主提交工程。

## 当前实现

- 顶层工程：`thinpad_top.xpr`
- 顶层模块：`thinpad_top.srcs/sources_1/new/thinpad_top.v`
- CPU 内核：`thinpad_top.srcs/sources_1/new/mycpu_top.v`
- 总线与外设：`interconnect.v`、`sram_ctrl.v`、`uart_ctrl.v`
- CSR/异常：`csr_file.v`
- 约束文件：`thinpad_top.srcs/constrs_1/new/thinpad_top.xdc`

当前主线实现采用单发射多周期控制核，优先目标是稳定通过功能验证并兼容 Vivado 2019.2 工程流。

## 地址约定

- BaseRAM: `0x8000_0000` - `0x803f_ffff`
- ExtRAM: `0x8040_0000` - `0x807f_ffff`
- UART data: `0xbfd0_03f8`
- UART status: `0xbfd0_03fc`

## 本地验证

- 汇编样例：`asm/user-sample.s`
- 仿真 testbench：`thinpad_top.srcs/sim_1/new/tb.sv`
- testbench 默认加载：`asm/user-sample.bin`
- testbench 默认检查 ExtRAM 前 8 个 word 是否写入斐波那契结果 `2,3,5,8,13,21,34,55`
- 默认样例从 `0x8000_0000` 复位入口开始执行，与当前 CPU 复位 PC 和链接地址保持一致

如果本机已安装 LoongArch 交叉工具链，可执行：

```powershell
make -C asm
```

如果当前机器没有 LoongArch 交叉工具链，也可以直接生成默认样例二进制：

```powershell
powershell -ExecutionPolicy Bypass -File .\asm\generate_user_sample_bin.ps1
```

如果本机已安装 Verilator，可执行：

```powershell
python .ci-scripts/run-linter.py thinpad_top.xpr
```

Vivado 2019.2 下建议执行：

1. 打开 `thinpad_top.xpr`
2. 运行 `Run Simulation`
3. 运行 `Generate Bitstream`
4. 检查 `synth_1` / `impl_1` 的 Error、Critical Warning、Timing Summary

## 去重与提交建议

- 提交时只保留当前主工程目录，不要把仓库根目录下的参考工程一起打包。
- 常量定义统一收敛到 `cpu_defs.vh`，避免地址和异常码在多个 RTL 文件中重复散落。
- `thinpad_top.xpr` 中保留了 `pll_example` IP 条目以兼容原始 Vivado 工程；当前顶层 RTL 未实际依赖该 IP。

## 当前环境限制

当前工作环境未检测到：

- `vivado`
- `verilator`
- `iverilog`
- `loongarch32r-linux-gnusf-gcc`

因此本次整理重点放在工程一致性、验证入口、可交付性和明显 RTL 缺陷修复上；Vivado 2019.2 综合/实现仍需在安装 Vivado 的机器上最终复核。
