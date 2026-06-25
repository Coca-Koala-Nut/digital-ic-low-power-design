# 专题 03 · FSM 编码 —— DC 功耗对照脚本
# 目的: 对照 one-hot(bad) vs gray(good) 的状态寄存器组 internal switching power
# 用法 (在有 dc_shell 的机器上): cd 03_fsm_encoding && dc_shell -f run_power.tcl
# 前置: 先 `make 03` 生成 fsm.vcd

# ---- 工艺库: 把 your_std_cell.db 换成真实 PDK 的 .db (如 saed32rvt_ss0p95v125c.db) ----
set search_path ". $search_path"
set link_library [list * your_std_cell.db]
set target_library your_std_cell.db

analyze -format verilog {bad_fsm.v good_fsm.v}

# ---- bad: one-hot ----
elaborate bad_fsm; current_design bad_fsm; link; compile
read_vcd -strip_path tb_fsm_encoding.u_bad fsm.vcd
report_power > rpt_bad_power.rpt

# ---- good: gray (可显式重编码确认) ----
elaborate good_fsm; current_design good_fsm; link
set_fsm_encoding -type gray [find / -hierarchy -design good_fsm]
compile
read_vcd -strip_path tb_fsm_encoding.u_good fsm.vcd
report_power > rpt_good_power.rpt

puts "==== 03 power: 对照 rpt_bad_power.rpt vs rpt_good_power.rpt ===="
puts "看 FSM 寄存器组 (state) 的 internal switching power: gray 应明显低于 one-hot"