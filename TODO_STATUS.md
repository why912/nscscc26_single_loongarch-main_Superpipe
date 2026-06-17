# 当前推进状态

## 已完成

- 主线工程定位为 `2025_nscscc_个人赛模版工程_la32r`
- 顶层已接入 `mycpu_top + interconnect + SRAM + UART`
- 增加统一常量头文件 `cpu_defs.vh`
- 修复 `interconnect` 中 UART/非法地址请求可能同拍返回 `addr_ok` 与 `data_ok` 的握手问题
- 补齐 `pll_example_stub.v`，避免工程解析/lint 因缺失 stub 直接失败
- `tb.sv` 默认改为加载 `asm/user-sample.bin`
- `tb.sv` 增加斐波那契写回自动检查与超时退出
- 修正 `tb.sv` 的 ExtRAM 读回拼接顺序，避免仿真自检误判
- 增加 `README_CPU.md`、`check_environment.ps1`、`build_submission.ps1`
- 增加 `asm/generate_user_sample_bin.ps1`，在无 LoongArch 交叉工具链时也能生成默认样例 bin
- 已生成默认样例镜像 `asm/user-sample.bin`
- `mycpu_top.v` 已将移位与字节/半字写回打包逻辑收敛为公共函数，减少重复实现
- `mycpu_top.v` 增加特权等级错 `IPE` 路径，并从 CSR 导出当前 PLV 做权限判断

## 当前主线能力

- 支持 BaseRAM / ExtRAM / UART 地址译码
- 支持基础整数指令、访存、分支、CSR、异常、计数器、LL/SC 的单核控制路径
- 顶层保持 Vivado 2019.2 工程文件和 XDC 约束

## 仍需在带工具环境中完成

- 用 Vivado 2019.2 运行仿真，确认 `tb.sv` 自动检查通过
- 用 Vivado 2019.2 运行综合与实现，检查：
  - Error
  - Critical Warning
  - Timing Summary
  - bitstream 生成
- 结合正式 C1/C2/C3 测试包继续补功能覆盖
- 编写最终比赛设计文档

## 风险提示

- 当前环境没有 Vivado / Verilator / Icarus / LoongArch 工具链，无法在本机完成最终综合与仿真闭环
- 仓库根目录包含多个参考工程，最终提交时必须只打包主工程目录，避免重复代码和无关文件
