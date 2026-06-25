# 专题 04 · 复位树 —— DC 功耗/约束脚本
# 目的: 对照同步复位 vs 异步复位+同步释放 的 clock tree 功耗; 给出复位网络约束
# 用法 (在有 dc_shell 的机器上): cd 04_reset_tree && dc_shell -f run_power.tcl
# 前置: 先 `make 04` 生成 rst.vcd

# ---- 工艺库: 把 your_std_cell.db 换成真实 PDK 的 .db (如 saed32rvt_ss0p95v125c.db) ----
set search_path ". $search_path"
set link_library [list * your_std_cell.db]
set target_library your_std_cell.db

analyze -format verilog {sync_reset.v reset_synchronizer.v}

# ---- 同步复位: 复位是普通时序路径, STA 友好 ----
elaborate sync_reset; current_design sync_reset; link; compile
read_vcd -strip_path tb_reset_tree.u_sync rst.vcd
report_power > rpt_sync_power.rpt

# ---- 异步复位+同步释放 ----
elaborate reset_synchronizer; current_design reset_synchronizer; link; compile
read_vcd -strip_path tb_reset_tree.u_async rst.vcd
report_power > rpt_async_power.rpt

# ---- 复位网络约束 (大扇出复位树交给后端 RTS) ----
# set_ideal_network [get_ports async_rst_n]       ;# 复位源理想化, 交 RTS 综合扇出
# set_max_fanout 200 [current_design]            ;# 复位扇出上限, 控 IR-Drop

puts "==== 04 power: 见 rpt_sync_power.rpt / rpt_async_power.rpt ===="
puts "异步复位大扇出复位树功耗/IR-Drop 交后端 RTS 均衡; 复位释放必须同步化防亚稳态"