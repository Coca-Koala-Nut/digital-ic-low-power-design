#!/usr/bin/env bash
# 专题 05: 门级仿真 + 功耗签核波形流程 (VCS + PTPX)
# 用法: ./run_gate.sh WORST   或   ./run_gate.sh TYPICAL
#
# DUT 依赖: 本专题 DUT 复用 02_clock_gating/good_gating.v (跨目录相对路径 ../02_clock_gating/)。
#   - RTL 阶段直接用该 .v; 门级阶段先用 DC 综合出 good_gating.v.syn.v + good_gating.sdf
#     (模块名相同, tb 不用改一行)。
#   - 详见 02_clock_gating/NOTES.md 的 ICG 黄金模板与 README.md 的"复用关系"。
set -e
SCN=${1:-TYPICAL}
WDEF=$([ "$SCN" = "WORST" ] && echo "-DWORST" || echo "")
LIB=your_std_cell_lib     # ← 改成真实 PDK 目录, 该目录下需有 std_cell.v (以及同 PVT 角的 .db 给 ptpx.tcl)
TOP=good_gating

# ===== 1. RTL 仿真确认功能 (可选) =====
iverilog -g2012 $WDEF -o rtl.vvp ../02_clock_gating/good_gating.v tb_gate_level.v && \
  vvp rtl.vvp || true

# ===== 2. 门级仿真 (VCS + SDF 反标) =====
# 先用 DC 综合出网表 + SDF:
#   dc_shell -f synth.tcl   # 产出 ${TOP}.v.syn.v 和 ${TOP}.sdf
vcs -full64 +vcs+fsdbon+1 -debug_access+all \
    -sdf typ:tb_gate_level.dut:${TOP}.sdf \
    $WDEF +define+DUMP_FSDB \
    ${LIB}/std_cell.v \
    ${TOP}.v.syn.v \
    tb_gate_level.v
./simv

# ===== 3. PTPX 功耗反标 (用门级 FSDB) =====
pt_shell -f ptpx.tcl -x "set SCN $SCN; set VCD gate_level.fsdb"
# ptpx.tcl 里:
#   read_netlist ${TOP}.v.syn.v
#   read_sdc ${TOP}.sdc
#   set_power_analysis_waveform -format FSDB -import ${VCD} -scope tb_gate_level.dut
#   set_power_analysis_options -waveform_analysis -static
#   report_power > power_${SCN}.rpt