# 低功耗数字芯片设计学习工程

围绕"写代码 / 跑仿真 / 看综合报告必须落实的 5 个硬核动作"组织。每个专题都给
**反例 vs 正解 RTL + 自检 testbench + NOTES.md**, 便于在 DC 综合报告中对照门控/隔离/翻转是否生效。

> 知识来源: 低功耗数字芯片设计的 5 个核心关注点。本工程把每条变成可跑、可对照的实例。

## 5 个专题

| # | 专题 | 关键词 | 核心反例→正解 |
|---|---|---|---|
| 01 | `01_operand_isolation/` | 操作数隔离 | 无使能加法器狂翻 → **输入锁存钳位** + `set_operand_isolation` |
| 02 | `02_clock_gating/` | 时钟门控 | enable 深组合塞 if → **打一拍干净 enable** 推断 ICG + 手动 ICG + `dont_touch` |
| 03 | `03_fsm_encoding/` | FSM 编码 | one-hot 无 default → **gray + default 兜底** + `set_fsm_encoding` |
| 04 | `04_reset_tree/` | 复位树 | 单一异步大扇出复位 → **异步复位+同步释放(两级同步器)**, RTS 分散扇出, IR-Drop |
| 05 | `05_gate_level_power/` | 门级功耗签核 | RTL 看功耗精度有限(非签核) → **门级+SDF 反标**, WORST/TYPICAL 两波形, PA 交接清单 |

## 快速开始

`Makefile` 自动适配两种仿真器：**优先 iverilog，没装则用 VCS**，两者都没有会报错提示。无需手动选，`make 01` 在两种环境下都能跑。

```bash
make 01        # 跑专题 01 (功能自检 + 自动打印翻转对照 + dump VCD)
make all       # 跑 01/02/03/04
make 05rtl     # 05 的 RTL 功能验证 (门级流程见 05/run_gate.sh)
make 05worst   # 05 RTL 最大翻转用例 (-DWORST)
make 01power   # DC 功耗对照 (需 dc_shell, 见各专题 run_power.tcl); 02~05 同理
make wave01    # gtkwave 看波形
make clean     # 清理仿真中间产物 (*.vvp/*.vcd/*.simv/*.rpt 等)
```

- **iverilog**: `make` 调 `iverilog -g2012 + vvp`。
- **VCS**: 自动改走 `vcs -full64 -R -sverilog -timescale=1ns/1ps -top <tb模块>` 编译即跑。
- **自动证据**: 各专题 testbench 内置翻转/门控计数器, `make 0X` 跑完直接在终端打印量化结论 (操作数隔离翻转差、门控时钟是否停止、gray vs one-hot 翻转 bit、复位树特性), 不开波形也有结论。
- **功耗签核**: `make 0Xpower` 调 dc_shell (01~04) / pt_shell (05) 跑对照脚本, 各目录 `run_power.tcl` / `run_ptpx.tcl` 已写好。**运行前必须先把脚本里的 `your_std_cell.db` 占位符替换成真实工艺库**, 见下节"工艺库占位符配置"。
- 想看波形: `make wave01` (gtkwave) 或用 verdi 看 05 的 FSDB。

### 工具依赖
- **仿真**: `iverilog` (开源, 推荐; `sudo apt install iverilog`) 或 Synopsys `vcs`，二选一即可。
- **综合**: Synopsys `dc_shell` (各 NOTES 里有 `insert_clock_gating` / `set_operand_isolation` / `set_fsm_encoding` 脚本)。
- **功耗签核**: `pt_shell` (PTPX) + 门级 FSDB (专题 05)。
- **波形**: `gtkwave` 看 VCD, 或 `verdi` 看 FSDB。

### 工艺库占位符配置（DC/PTPX 前必须改）
本工程所有 DC/PTPX 脚本都用 `your_std_cell.db` 作为**占位符**, 代表你实际 PDK 的标准单元 `.db` 库。若不改, DC 会把 RTL 映射到不存在的库, 综合直接失败。

需要修改的文件:
- `01_operand_isolation/run_power.tcl`
- `02_clock_gating/run_power.tcl`
- `03_fsm_encoding/run_power.tcl`
- `04_reset_tree/run_power.tcl`
- `05_gate_level_power/run_ptpx.tcl`
- `05_gate_level_power/run_gate.sh` 中的 `LIB=your_std_cell_lib`

改成什么:
1. **真实 `.db` 文件**: 找到你 PDK 的 Synopsys Liberty 库, 例如:
   - SAED 32nm: `saed32rvt_ss0p95v125c.db` (worst), `saed32rvt_tt0p85v25c.db` (typical)
   - TSMC 28nm: `tcbn28hpcplustt0p9v25c.db` / `tcbn28hpcplusffg0p88vm40c.db`
   - 其他 PDK 类似, 命名通常含 `tt`/`ss`/`ff` 工艺角。
2. **建议改法**: 把脚本里的 `your_std_cell.db` 直接替换成你要用的那个 `.db` 文件名; 若 `.db` 不在当前目录, 同时把库路径加到 `search_path`。
3. **门级仿真 (专题 05)**: 除了 `.db`, 还需要同一 PVT 角下的 Verilog 模型 `std_cell.v`, 所以 `run_gate.sh` 里的 `LIB` 应指向工艺库目录。

示例 (TSMC 28nm worst case):
```tcl
set search_path ". /path/to/tsmc28hpcplus/lib $search_path"
set link_library  [list * tcbn28hpcplusss0p9v125c.db]
set target_library tcbn28hpcplusss0p9v125c.db
```

如果你只是想跑 RTL 仿真/学习概念, 不跑 DC, 则无需关心此占位符。

## 学习路线 (建议顺序)

1. **01 操作数隔离** — 理解动态功耗 `P=αCV²f` 里 α 是什么, RTL 怎么从源头掐 α。
2. **02 时钟门控** — 低功耗最大杠杆, 掌握 ICG 黄金模板 + DC 自动/手动两种插法。
3. **03 FSM 编码** — 小而完整的例子, 体会编码风格对翻转率的影响 + default 的可靠性意义。
4. **04 复位树** — 全局信号的"软处理", 把低功耗和 IR-Drop/可靠性连起来。
5. **05 门级功耗签核** — 综合性的收尾: 用 02 的 `good_gating` 做 DUT, 走完"综合→门级仿真→PTPX"签核闭环。

## 复用关系 (工程关键点)
- 专题 05 的 DUT **复用 02 的 `good_gating`**: 门级仿真时把 `.v` 换成综合后 `good_gating.v.syn.v`, **tb 不用改一行** (模块名相同)。
- `02_clock_gating/icg_cell.v` 里的 `icg_cell` 是**行为级仿真模型**, 流片需替换为工艺库 `CKLNQ`/`CKGTE` (代码里 `ifdef SYNTHESIS` 留了替换位置); 带 `scan_en`/TE 供 DFT (见手册 L3.7)。`gated_reg.v` 用它封装门控寄存器组。

## 每个 NOTES 都含
- 反例 vs 正解对照表
- DC/PT 综合脚本片段
- `report_power` / `report_clock_gating` 看什么
- 2 道思考题 (检验是否真懂)

## 配套手册

`digital_chip_low_power_design_handbook.html` 是一份独立的低功耗设计学习手册，按
**L1 系统架构 → L2 RTL/微架构 → L3 门级/物理 → L4 工艺/器件 → Flow 管理流程** 四层抽象 + 一条流程组织，
含反向决策树、术语表、延伸阅读。直接用浏览器打开即可阅读。

## 仓库内容

学习/参考所需文件均纳入版本控制：5 个专题目录、`Makefile`、`README.md`、手册 HTML。
仿真中间产物（`*.vvp`/`*.vcd`/`*.simv`/`*.fsdb` 等）由 `.gitignore` 忽略，不进仓库。