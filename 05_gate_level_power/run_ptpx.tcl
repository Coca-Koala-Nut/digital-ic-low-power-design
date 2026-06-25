# 专题 05 · 门级功耗签核 —— PTPX (pt_shell) 脚本
# 目的: 用门级 FSDB/VCD 反标真实翻转, 产出签核级功耗报告 (WORST/TYPICAL 各一份)
# 用法 (在有 pt_shell 的机器上): cd 05_gate_level_power && pt_shell -f run_ptpx.tcl
# 前置: 先门级仿真产出 gate_level.fsdb (见 run_gate.sh)

# ---- 工艺库 + 门级网表: 把 your_std_cell.db 换成真实 PDK 的 .db ----
set search_path ". $search_path"
set link_library [list * your_std_cell.db]
set target_library your_std_cell.db

read_verilog good_gating.v.syn.v    ;# 综合后门级网表
current_design good_gating; link

read_sdc good_gating.sdc            ;# 时钟/约束
read_sdf good_gating.sdf            ;# 反标真实延迟

# ---- 反标翻转活动 (scope 必须精确到 dut, 否则把 tb 翻转算进去) ----
read_fsdb gate_level.fsdb -strip_path {tb_gate_level.dut}
# 或 VCD: read_vcd gate_level.vcd -strip_path {tb_gate_level.dut}

# ---- 两种 case 各报一份 ----
report_power > power_TYPICAL.rpt
# WORST case 重新仿真产出 gate_level_worst.fsdb 后再跑一遍, 存 power_WORST.rpt

puts "==== 05 ptpx: 见 power_TYPICAL.rpt ===="
puts "对照 WORST(功耗上限/IR-Drop) vs TYPICAL(平均功耗/续航); 交付时附 PA 交接清单 (见 NOTES)"