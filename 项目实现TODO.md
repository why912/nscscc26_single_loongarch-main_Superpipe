# 2026 龙芯杯个人赛 LoongArch 模板工程项目实现 TODO

## 1. 文档目标

本文档用于指导 `2025_nscscc_个人赛模版工程_la32r` 的后续 RTL 开发。任务拆分依据 `2026年全国大学生计算机系统能力大赛_CPU_设计赛_龙芯杯_个人赛_LoongArch_技术方案.pdf`，并参考本目录模板工程、`NSCSCC2025_LoongArch-main` 与 `nscscc24_single_loongarch-main` 中已有实现的工程组织方式。

总体策略：先完成可验证的单发射顺序流水线微系统，通过 C1/C2/C3 功能测试和监控程序；在功能闭环稳定后，再加入 ICache、分支预测、write buffer 等性能优化。2026 技术方案明确 LoongArch 基准指令集不含浮点指令，也不含 TLB/MMU 相关特权指令功能，因此 TLB/MMU 不进入主线 TODO。

## 2. 技术要求摘要

- [ ] 支持 LoongArch 基准指令集要求范围内的基础整数指令、例外与中断等特权功能。
- [ ] 初赛微系统可使用 FPGA 片内存储器，指令存储器不少于 8KB，数据存储器不少于 8KB。
- [ ] 初赛微系统也可使用实验板两组 32 位 4MB SRAM，共 8MB，作为程序和数据存储。
- [ ] CPU 核需要能通过接口与 I/O 设备通信，C2 起要求支持 UART。
- [ ] 功能测试按 C1、C2、C3 三级推进：C1 跑 SRAM 斐波那契程序，C2 支持 C2 指令集、3 条随机分配指令和 UART，C3 支持 C3 指令集并运行 LoongArch 监控程序。
- [ ] 通过 C3 功能测试后，再用监控程序加载性能基准测试程序，以运行时间作为性能评价依据。
- [ ] 提交内容必须包含完整 VerilogHDL 源码、FPGA 管脚约束、Vivado 项目文件和设计文档。
- [ ] 借鉴或使用第三方源码/IP 时，必须在设计文档中明确说明。

## 3. 模板工程现状

- 顶层文件：`thinpad_top.srcs/sources_1/new/thinpad_top.v`，当前主要是 PLL、LED、UART 回环和 VGA 演示逻辑。
- 仿真文件：`thinpad_top.srcs/sim_1/new/tb.sv`，已实例化 BaseRAM、ExtRAM、Flash 模型，并通过 `BASE_RAM_INIT_FILE`、`EXT_RAM_INIT_FILE`、`FLASH_INIT_FILE` 加载初始化文件。
- 汇编样例：`asm/user-sample.s`，当前默认链接地址为 `0x8000_0000`，样例将斐波那契结果写入 `0x8040_0000` 起始区域。
- CI 流程：`.gitlab-ci.yml` 会运行 `make -C asm`、Verilator lint 和 Vivado 2019.2 bitstream 生成。
- 板级资源：50MHz/11.0592MHz 时钟、两组 4MB SRAM、UART、Flash、LED、数码管、按键、拨码、VGA。

## 4. 参考实现风格

- `NSCSCC2025_LoongArch-main/soc_design/src/mycpu_top.v` 采用 `mycpu_top + inst_sram/data_sram 类 SRAM 握手接口`，内部按 `IF/ID/EX/ME/WB`、`icache`、`btb`、`writefifo`、`interconnect` 拆分，适合作为本项目的主参考风格。
- `NSCSCC2025_LoongArch-main/soc_design/src/interconnect.v` 和 `template/interconnect.v` 已体现常用地址映射：BaseRAM、ExtRAM、UART 统一接入类 SRAM 总线。
- `nscscc24_single_loongarch-main` 展示了 `Core + ICache + 内存控制 + UART` 的紧凑实现方式，以及动态分支预测、双发射等性能方向，可作为后期优化参考。
- 后续新增模块建议保持“小模块、清晰握手、级间总线集中定义”的风格，避免把译码、异常、访存和前递塞进一个超大 always 块。

## 5. 推荐目录与模块规划

在模板工程 `thinpad_top.srcs/sources_1/new` 下逐步新增以下文件或同等命名模块：

- [ ] `cpu_defs.vh`：全局参数、总线宽度、CSR 编号、异常码、ALU/访存/分支操作编码。
- [ ] `mycpu_top.v`：CPU 核顶层，对外提供 inst/data 类 SRAM 接口和 debug writeback 接口。
- [ ] `if_stage.v`：PC 选择、取指请求、取指返回、分支/异常重定向。
- [ ] `id_stage.v`：指令译码、立即数生成、寄存器读、非法指令识别。
- [ ] `ex_stage.v`：ALU、分支判定、乘除法入口、CSR 指令入口。
- [ ] `mem_stage.v`：load/store 地址生成、字节使能、访存等待、load 数据整理。
- [ ] `wb_stage.v`：寄存器写回、debug 写回口、异常提交口。
- [ ] `regfile.v`：32 个通用寄存器，支持读写旁路或写优先策略。
- [ ] `csr_file.v`：CRMD、PRMD、ECFG、ESTAT、ERA、EENTRY、BADV、TID、TCFG、TVAL、TICLR、SAVE 等最小 CSR 集。
- [ ] `hazard_unit.v`：流水线 stall、flush、前递、load-use、CSR 相关控制。
- [ ] `sram_ctrl.v`：异步 SRAM 读写控制，可参考已有 `sram_ctrl` 或 `sram_ctrl3`。
- [ ] `interconnect.v`：inst/data 请求仲裁，BaseRAM/ExtRAM/UART 地址译码。
- [ ] `uart_ctrl.v`：内存映射 UART 控制器，可复用模板中的 `async_receiver/async_transmitter`。
- [ ] `icache.v`、`branch_predictor.v`、`write_buffer.v`：功能稳定后的性能扩展模块。

## 6. 地址空间与接口约定 TODO

初版先按参考工程常用约定实现，后续以官方测试文档为最终准绳：

- [ ] BaseRAM：`0x8000_0000` 到 `0x803F_FFFF`，映射到 `base_ram_addr[19:0]`。
- [ ] ExtRAM：`0x8040_0000` 到 `0x807F_FFFF`，映射到 `ext_ram_addr[19:0]`。
- [ ] UART 数据寄存器：`0xBFD0_03F8`，读接收数据，写发送数据。
- [ ] UART 状态寄存器：`0xBFD0_03FC`，至少提供接收有效和发送空闲状态。
- [ ] 样例程序入口当前按 `asm/Makefile` 的 `0x8000_0000`，C1/C2/C3 测试入口按官方测试包再确认。
- [ ] `mycpu_top` 外部接口保持类 SRAM 握手：`req/wr/size/wstrb/addr/wdata/addr_ok/data_ok/rdata`。
- [ ] 指令通路只发读请求，数据通路支持读写请求；外设请求只从 data 通路发起。
- [ ] 未使用 Flash/VGA 时给出安全默认值，避免综合或上板出现悬空与总线争用。

验收标准：仿真中 CPU 能从约定入口持续取指；BaseRAM、ExtRAM、UART 访问能被 `interconnect` 正确译码；未使用外设信号无 `X/Z`。

## 7. 阶段一：顶层替换与最小取指闭环

目标：替换演示逻辑，跑通 `thinpad_top -> mycpu_top -> interconnect -> SRAM` 的最小取指路径。

- [ ] 保留模板顶层端口和 XDC，不改板级引脚定义。
- [ ] 保留 PLL 生成用户时钟，统一复位为异步进入、同步释放。
- [ ] 在 `thinpad_top.v` 中实例化 `mycpu_top`、`interconnect`、SRAM 控制器、UART 控制器。
- [ ] 移除或隔离 LED 流水灯、串口回环、VGA 彩条等演示逻辑，避免多驱动。
- [ ] 实现 `if_stage` 的 PC 寄存器、顺序 PC、复位入口、取指请求保持和返回接收。
- [ ] 在无分支、无异常场景下，将 `inst_sram_req` 发到 BaseRAM 并取回 32 位指令。
- [ ] 将当前 PC 或低位状态接到 LED/数码管，便于上板观察是否活着。
- [ ] 修改 `tb.sv` 的初始化文件路径使用本地可配置参数，能加载 `asm/user-sample.bin`。

验收标准：运行样例二进制时，波形中能看到 PC 按 4 递增，`inst_sram_data_ok` 正常返回，取回指令与反汇编一致。

## 8. 阶段二：C1 最小 CPU 内核

目标：用最少指令跑通 SRAM 上的斐波那契程序。

- [ ] 建立单发射顺序流水线，建议先采用 IF/ID/EX/MEM/WB 五级或 IF/ID/EX/WB 四级，不急于双发射。
- [ ] 实现通用寄存器堆，保证 `$r0` 恒为 0，写回同周期读同寄存器行为可预测。
- [ ] 完成立即数生成：`si12`、`ui12`、`si20`、`offs16`、`offs26`、`ui5`。
- [ ] 实现 C1 所需基础指令，至少覆盖样例中的 `addi.w`、`lu12i.w`、`add.w`、`st.w`、`bne`、`jirl`，并根据 C1 官方测试包补齐。
- [ ] 实现 ALU 基础功能：加减、逻辑、比较、移位、PC 相对加法。
- [ ] 实现分支跳转：`b`、`bl`、`jirl`、条件分支目标计算和流水线 flush。
- [ ] 实现 `st.w`、`ld.w`，先支持自然对齐字访问。
- [ ] 实现基础冒险控制：EX/MEM/WB 前递、load-use 停顿、分支 flush。
- [ ] 输出 debug 写回口：`debug_wb_pc`、`debug_wb_rf_we`、`debug_wb_rf_wnum`、`debug_wb_rf_wdata`。

验收标准：C1 斐波那契程序可在仿真中把正确结果写入指定 SRAM 地址；无 `X/Z`、无 PC 跑飞、无寄存器写回错位。

## 9. 阶段三：C2 指令、随机指令与 UART

目标：通过 C2 功能要求，支持 UART 和随机分配指令扩展。

- [ ] 根据官方 C2 指令表补齐算术、逻辑、移位、比较、访存、跳转指令。
- [ ] 预留“随机 3 条指令”快速接入位置：译码表、ALU/LSU/CSR 执行入口、单指令测试模板。
- [ ] 访存支持 `ld.b/ld.bu/ld.h/ld.hu/ld.w` 和 `st.b/st.h/st.w`，正确生成 `wstrb` 和 load 符号/零扩展。
- [ ] 检查 byte/halfword 地址低位选择，保证 SRAM 大端/小端装载方式与测试二进制一致。
- [ ] 接入内存映射 UART：`0xBFD0_03F8` 数据、`0xBFD0_03FC` 状态。
- [ ] UART 发送：写数据寄存器时等待发送器空闲，发送 `wdata[7:0]`。
- [ ] UART 接收：读状态可看到接收有效，读数据寄存器后清除接收有效。
- [ ] 将外设等待接入流水线 stall，不能让访存指令提前写回。
- [ ] 给 UART 写一个仿真用 loopback 或简单发送测试，确认监控程序前置 I/O 能工作。

验收标准：C2 指令测试通过；UART 可在仿真和板上收发字节；访问 UART 时 CPU 不死锁、不重复提交访存指令。

## 10. 阶段四：C3、CSR、例外与中断

目标：运行大赛提供的 LoongArch 监控程序。

- [ ] 按 LoongArch 32 位精简版和官方 C3 测试要求列出最终指令清单，逐条标记实现状态。
- [ ] 实现 CSR 访问指令：`csrrd`、`csrwr`、`csrxchg`。
- [ ] 实现例外返回：`ertn`。
- [ ] 实现系统/调试类指令中 C3 需要的部分，例如 `syscall`、`break`、`idle`，以官方测试为准。
- [ ] 实现最小 CSR 集：`CRMD`、`PRMD`、`ECFG`、`ESTAT`、`ERA`、`EENTRY`、`BADV`、`SAVE0~SAVE3`、`TID`、`TCFG`、`TVAL`、`TICLR`。
- [ ] 实现例外类型采集：取指地址错、地址非对齐、非法指令、特权指令错、系统调用、断点、外部中断、定时器中断。
- [ ] 统一例外提交点：只允许最老有效指令提交例外，flush 后级错误路径。
- [ ] 进入例外时更新 `ERA/PRMD/ESTAT/BADV`，PC 跳转到 `EENTRY`。
- [ ] 执行 `ertn` 时恢复 `CRMD` 状态，PC 跳转到 `ERA`。
- [ ] 实现定时器中断逻辑，支持 `TCFG` 使能、周期模式、`TVAL` 递减和 `TICLR` 清除。
- [ ] 处理 CSR 写后读相关，给 CSR 读写加入前递或停顿。
- [ ] 明确不实现 TLB/MMU 维护指令；若测试中出现相关编码，按官方要求作为非法指令或未实现路径处理。

验收标准：C3 指令测试和异常测试通过；监控程序能启动、通过 UART 交互并加载程序；中断/异常/返回路径可重复验证。

## 11. 阶段五：微系统稳定性与监控程序适配

目标：让 CPU 不只会跑单个测试，而是能稳定作为一个 LoongArch 微系统工作。

- [ ] 对指令取指和数据访存做仲裁优先级约定，先保证数据访存不会被取指饿死。
- [ ] 检查 `addr_ok/data_ok` 生命周期：请求被接受、等待返回、返回提交必须一一对应。
- [ ] 对 SRAM 控制器做读写保持：地址、写数据、字节使能在访问期间保持稳定。
- [ ] 避免 BaseRAM 数据总线争用：写周期驱动，读周期高阻。
- [ ] 对同时访问 BaseRAM/ExtRAM/UART 的情况做状态机覆盖。
- [ ] 对取指 miss/访存等待/分支 flush/异常 flush 组合场景做仿真。
- [ ] 给监控程序常用路径加 ILA 观测点：PC、指令、写回、data_req、data_addr、data_ok、UART 状态。
- [ ] 记录板上稳定主频，先以稳定通过为第一目标，再调高 PLL 频率。

验收标准：监控程序长时间运行不挂死；加载多轮小程序后结果一致；板上复位、UART 交互、SRAM 读写稳定。

## 12. 阶段六：性能优化

目标：在 C3 功能稳定后提升基准测试运行时间。

- [ ] 增加性能计数器：周期数、提交指令数、取指等待、访存等待、分支 flush、异常次数、UART 等待。
- [ ] 加入 ICache：先做直接映射或小容量组相联，支持命中快速返回、未命中 refill。
- [ ] 优化 SRAM 访问周期，分别测 BaseRAM/ExtRAM 最小安全读写等待。
- [ ] 增加 write buffer，让普通 store 不长期阻塞后续非相关指令。
- [ ] 增加静态分支预测，再升级到 2-bit BHT + BTB；先保证错误预测恢复正确。
- [ ] 拆分关键路径：译码表、ALU 比较、load 数据选择、CSR 写回、分支目标选择。
- [ ] 评估乘除法实现：乘法可多周期或 DSP 化，除法使用迭代单元并纳入 stall。
- [ ] 每轮优化记录 Vivado WNS、最高稳定频率、功能回归结果和性能基准时间。
- [ ] 若单发射性能接近瓶颈，再评估双发射；必须先解决同拍 RAW/WAW、双访存顺序和分支优先级。

验收标准：性能优化后完整回归仍通过；基准程序时间下降可复现；时序无负裕量或板上稳定运行。

## 13. 验证 TODO

- [ ] 为每个新增模块准备最小 testbench 或 directed test。
- [ ] 汇编级单测：ALU、分支、load/store、CSR、异常、UART。
- [ ] 随机指令短程序：寄存器相关、load-use、连续跳转、访存交错。
- [ ] 反汇编对照：每次出错先定位第一条 PC/写回不一致的指令。
- [ ] 波形分组：每级 PC/inst/valid/allowin、寄存器写回、CSR 写回、总线握手。
- [ ] Lint：运行 `.ci-scripts/run-linter.py thinpad_top.xpr`，清理多驱动、未连接 input、隐式 wire。
- [ ] 综合：定期用 Vivado 2019.2 检查 Error、Critical Warning、Timing Summary。
- [ ] 上板：从低频开始，先跑 SRAM 样例，再跑 UART，再跑监控程序。
- [ ] 回归记录：每个阶段保存测试命令、输入 bin、通过截图或日志、失败波形定位结论。

## 14. 开发顺序建议

1. 顶层替换、复位、取指、SRAM 控制。
2. C1 最小指令、寄存器堆、ALU、分支、字访存。
3. 前递、停顿、flush，稳定跑通斐波那契。
4. C2 指令补齐、字节/半字访存、UART。
5. C3 CSR、例外、中断、监控程序。
6. 微系统长稳测试和上板调试。
7. ICache、分支预测、write buffer、主频优化。
8. 设计文档、引用说明、提交包整理。

## 15. 风险清单

- [ ] 不要在 C1/C2 未稳定前引入复杂 Cache，否则取指错误和流水线错误会混在一起。
- [ ] 不要把 TLB/MMU 当作 2026 个人赛主线任务，技术方案已排除该范围。
- [ ] UART 访问必须纳入访存等待，否则监控程序容易偶发丢字节或重复发送。
- [ ] CSR 写后读、异常 flush、分支 flush 三类控制容易互相覆盖，需要统一优先级。
- [ ] SRAM `inout` 总线必须严格控制高阻与驱动时机，避免仿真 `X` 和板级争用。
- [ ] `default_nettype none` 下新增文件要显式声明所有信号，避免隐式线网问题。
- [ ] 借鉴参考工程源码时要保留来源记录，并在最终设计文档中说明。

## 16. 阶段完成记录

后续开发时建议在此处持续追加记录：

- [ ] C1 通过日期、提交标识、测试程序、关键波形。
- [ ] C2 通过日期、随机指令列表、UART 测试结果。
- [ ] C3 通过日期、监控程序版本、已实现 CSR/异常列表。
- [ ] 首次上板通过日期、PLL 频率、SRAM/UART 状态。
- [ ] 性能基准结果、优化项、Vivado 时序结果。
