# 专题 05 · 门级仿真与功耗签核 (Signoff)

## RTL 仿真看功耗的局限
- RTL 没有 std cell, 没有真实电容/翻转负载, 工具只能用默认 activity factor 估, 精度有限, **不能用于流片签核**。
- 但带 toggle 注入的 RTL 估算对**早期方向判断、模块级预算分配**仍有价值——并非一无是处。
- **流片签核必须**: 门级网表 + SDF 反标 (真实延迟) + 真实 VCD/FSDB (真实翻转率)。

## 本专题在做什么
- DUT 直接复用 `../02_clock_gating/good_gating.v`。
- 门级仿真时把 RTL `.v` 换成综合后网表 `good_gating.v.syn.v` (模块名相同, **tb 不用改一行**)。
- 用例靠编译宏切换: 默认 `TYPICAL`; 加 `+define+WORST` 跑最大翻转。
- dump: 默认 VCD; 加 `+define+DUMP_FSDB` (VCS) dump FSDB 给 PTPX。

## 两个必须跑的波形
| 用例 | 目的 | 后端用途 |
|---|---|---|
| **WORST** (最大翻转) | 拉满 α, 估功耗上限、IR-Drop 峰值 | 电源网络裕量、电迁移 |
| **TYPICAL** (典型场景) | 真实工作模式平均功耗 | 电池续航、热设计 |

> 只跑功能 case 给后端是常见错误: 功能 case 翻转率不代表真实应用, 反标出的功耗报告全是废纸。

## PA (Power Analysis) 交接清单
交给后端/功耗组时**必须**随波形附上:
1. **测试用例名称**: 如 `AI_benchmark` / `Video_playback` / `Standby` —— PTPX 按 VCD 反标, 给错场景报告就错。
2. **波形格式**: FSDB (VCS) 优先; VCD 次之 (体积大、速度慢)。
3. **作用域 scope**: `tb_gate_level.dut`, 否则 PTPX 把 tb 信号也算进去。
4. **SDF 工艺角**: typ / worst / best, 标明反标用哪个。
5. **门控是否生效**: 附 `report_clock_gating` 摘要, 让 PA 知道哪些时钟域被门控。
6. **运行时长/采样率**: 长仿真可降采样, 但要说明, 否则平均功耗算错。

## 命令速查 (见 `run_gate.sh`)
> 运行前请先按 README.md「工艺库占位符配置」把 `run_ptpx.tcl` 里的 `your_std_cell.db` 以及 `run_gate.sh` 里的 `LIB=your_std_cell_lib` 换成真实 PDK，否则 DC/PTPX 会失败。

```bash
# RTL 功能验证 (典型)
iverilog -g2012 ../02_clock_gating/good_gating.v tb_gate_level.v -o gl.vvp && vvp gl.vvp
# RTL 最大翻转用例
iverilog -g2012 -DWORST ../02_clock_gating/good_gating.v tb_gate_level.v -o glw.vvp && vvp glw.vvp

# 门级 (VCS)
vcs -sdf typ:tb_gate_level.dut:good_gating.sdf -DWORST +define+DUMP_FSDB \
    std_cell.v good_gating.v.syn.v tb_gate_level.v
./simv   # 产出 gate_level.fsdb

# 功耗反标 (PTPX)
pt_shell -f ptpx.tcl   # report_power → power_WORST.rpt
```

## SDF 反标两种写法
- 命令行: `vcs -sdf typ:tb_gate_level.dut:good_gating.sdf` (推荐, tb 不耦合)
- tb 内: `initial $sdf_annotate("good_gating.sdf", dut);`
门级仿真出现 X 传播, 90% 是 SDF 角选错 / 复位时序没覆盖反标延迟。

## 思考题
1. 为什么 TYPICAL 用例的平均功耗可能比 WORST 低一个数量级? (门控在空闲段生效, α 大幅下降)
2. 如果给 PA 的 VCD scope 写成 `tb_gate_level` (含 tb), 功耗报告会怎么偏? (把 tb 驱动翻转算进 DUT, 偏高且无意义)