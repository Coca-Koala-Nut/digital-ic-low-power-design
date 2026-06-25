# 专题 01 · 操作数隔离 —— DC 功耗对照脚本
# 目的: 用 oi.vcd 反标翻转活动, 量化 good_adder 在 en=0 期间的功耗下降
# 用法 (在有 dc_shell 的机器上):
#   cd 01_operand_isolation
#   dc_shell -f run_power.tcl
# 前置: 先 `make 01` 生成 oi.vcd

# ---- 工艺库: 把 your_std_cell.db 换成真实 PDK 的 .db (如 saed32rvt_ss0p95v125c.db) ----
set search_path ". $search_path"
set link_library [list * your_std_cell.db]
set target_library your_std_cell.db

# ---- 读入两个设计 ----
analyze -format verilog {bad_adder.v good_adder.v}
elaborate bad_adder;  current_design bad_adder;  link; compile
elaborate good_adder; current_design good_adder; link; compile

# ---- 反标仿真翻转活动 (make 01 产出的 VCD) ----
read_vcd -strip_path tb_operand_isolation.u_bad  oi.vcd
read_vcd -strip_path tb_operand_isolation.u_good oi.vcd

# ---- 关键报告: 对照 internal switching power ----
current_design bad_adder;  report_power > rpt_bad_power.rpt
current_design good_adder; report_power > rpt_good_power.rpt

# good_adder 手动 RTL 已做输入钳位, 无需再插; 若用 bad_adder 演示自动插入:
# set_operand_isolation -on [get_cells u_adder] -isolation_type low_power \
#     -isolation_signal [get_ports en] -isolation_location input
# report_operand_isolation

puts "==== 01 power: 见 rpt_bad_power.rpt / rpt_good_power.rpt ===="
puts "对照 en=0 期间 good 的 internal switching power 是否 ≈ 0"