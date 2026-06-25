# 专题 02 · 时钟门控 —— DC 功耗对照脚本
# 目的: 看 report_clock_gating 里 good_gating 是否推断出 ICG, bad_gating 是否仅 Mux; 对照 report_power
# 用法 (在有 dc_shell 的机器上): cd 02_clock_gating && dc_shell -f run_power.tcl
# 前置: 先 `make 02` 生成 cg.vcd (反标翻转活动)

# ---- 工艺库: 把 your_std_cell.db 换成真实 PDK 的 .db (如 saed32rvt_ss0p95v125c.db) ----
set search_path ". $search_path"
set link_library [list * your_std_cell.db]
set target_library your_std_cell.db

# ---- 强制集成门控单元 (防毛刺时钟) ----
set_clock_gating_style -positive_edge_logic integrated -negative_edge_logic integrated

# ---- good_gating: 黄金模板, DC 自动推断 ICG ----
analyze -format verilog {good_gating.v icg_cell.v gated_reg.v bad_gating.v}
elaborate good_gating; current_design good_gating; link
insert_clock_gating -global
set_dont_touch [get_cells u_gated/u_icg]      ;# 手动 ICG 防拍平
compile
current_design good_gating; report_clock_gating > rpt_good_cg.rpt
read_vcd -strip_path tb_clock_gating.u_good cg.vcd
report_power > rpt_good_power.rpt

# ---- bad_gating: 复杂 enable 直塞 if, 有毛刺风险 ----
current_design bad_gating; link; compile
report_clock_gating > rpt_bad_cg.rpt
read_vcd -strip_path tb_clock_gating.u_bad cg.vcd
report_power > rpt_bad_power.rpt

puts "==== 02 power: 对照 rpt_good_cg.rpt vs rpt_bad_cg.rpt ===="
puts "good 应出现 ICG cell (CKLNQ/CKGTE), bad 多为 Mux; good 的 clock 功耗应更低"