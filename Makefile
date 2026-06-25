# 低功耗数字芯片设计学习工程 —— 统一仿真 Makefile
# 自动适配两种仿真器: iverilog (开源, 优先) 或 VCS (商业)。两者都没有则报错退出。
# 用法:
#   make 01        # 跑专题 01 (功能自检 + dump VCD)
#   make all       # 跑 01/02/03/04 (05 默认需门级网表)
#   make 05rtl     # 05 的 RTL 功能验证
#   make 05worst   # 05 RTL 最大翻转用例
#   make wave01    # gtkwave 打开 01 的 VCD
#   make clean     # 清理中间产物
#
# 仿真器选择: 优先 iverilog; 没装则用 VCS; 都没有提示安装。

IVER := $(shell command -v iverilog 2>/dev/null)
VCS  := $(shell command -v vcs 2>/dev/null)

ifeq ($(IVER),)
  ifeq ($(VCS),)
    $(error 未找到 iverilog 或 VCS。请安装其一: 开源 `sudo apt install iverilog`，或配好 Synopsys VCS 环境)
  endif
  SIM := vcs
else
  SIM := iverilog
endif

# 各专题源文件 (DUT 反例+正解 + testbench)
01_SRCS = 01_operand_isolation/bad_adder.v 01_operand_isolation/good_adder.v 01_operand_isolation/tb_operand_isolation.v
02_SRCS = 02_clock_gating/bad_gating.v 02_clock_gating/good_gating.v 02_clock_gating/icg_cell.v 02_clock_gating/gated_reg.v 02_clock_gating/tb_clock_gating.v
03_SRCS = 03_fsm_encoding/bad_fsm.v 03_fsm_encoding/good_fsm.v 03_fsm_encoding/tb_fsm_encoding.v
04_SRCS = 04_reset_tree/sync_reset.v 04_reset_tree/reset_synchronizer.v 04_reset_tree/tb_reset_tree.v
05_SRCS = 02_clock_gating/good_gating.v 05_gate_level_power/tb_gate_level.v

# 各专题 testbench 顶层模块 (VCS 需要 -top)
01_TOP = tb_operand_isolation
02_TOP = tb_clock_gating
03_TOP = tb_fsm_encoding
04_TOP = tb_reset_tree
05_TOP = tb_gate_level

.PHONY: all 01 02 03 04 05 05rtl 05worst 05power wave01 01power 02power 03power 04power clean

all: 01 02 03 04   # 05 默认需门级网表, 见 05_gate_level_power/run_gate.sh

# ── iverilog: 编译即跑 ──
# $(1)=输出名(同时是可执行)  $(2)=源文件
define run_iverilog
	iverilog -g2012 -o $(1).vvp $(2) && vvp $(1).vvp
endef

# ── VCS: vcs -R 编译即跑, -timescale 与 tb 一致, +vcs+finish+2 仿真结束自动退出 ──
# $(1)=输出名  $(2)=源文件  $(3)=顶层模块
define run_vcs
	vcs -full64 -R -sverilog -timescale=1ns/1ps +vpi -debug_access+all \
	    -top $(3) $(2) -o $(1).simv
endef

# ── 按仿真器分发: iverilog 走 run_iverilog, VCS 走 run_vcs ──
# 用法: $(call sim,输出名,源文件,顶层)
define sim
	$(if $(IVER),$(call run_iverilog,$(1),$(2)),$(call run_vcs,$(1),$(2),$(3)))
endef

01:
	$(call sim,01,$(01_SRCS),$(01_TOP))
	@echo "→ VCD: 01_operand_isolation/oi.vcd | 看波形: make wave01 | DC功耗对照: make 01power"

# 01 功耗对照 (需 dc_shell + 工艺库, 见 01_operand_isolation/run_power.tcl)
01power:
	cd 01_operand_isolation && dc_shell -f run_power.tcl
02:
	$(call sim,02,$(02_SRCS),$(02_TOP))
	@echo "→ VCD: 02_clock_gating/cg.vcd | DC门控+功耗对照: make 02power"
03:
	$(call sim,03,$(03_SRCS),$(03_TOP))
	@echo "→ VCD: 03_fsm_encoding/fsm.vcd | DC编码+功耗对照: make 03power"
04:
	$(call sim,04,$(04_SRCS),$(04_TOP))
	@echo "→ VCD: 04_reset_tree/rst.vcd | DC复位网络功耗: make 04power"

# 各专题功耗对照 (需 dc_shell/pt_shell + 工艺库, 见各目录 run_*.tcl)
02power:
	cd 02_clock_gating && dc_shell -f run_power.tcl
03power:
	cd 03_fsm_encoding && dc_shell -f run_power.tcl
04power:
	cd 04_reset_tree && dc_shell -f run_power.tcl

05:
	@echo "05 需门级网表+SDF, 见 05_gate_level_power/run_gate.sh (RTL 功能验证可用: make 05rtl; 功耗签核: make 05power)"

05rtl:
	$(call sim,05rtl,$(05_SRCS),$(05_TOP))
	@echo "→ VCD: 05_gate_level_power/gate_level.vcd | 最大翻转: make 05worst | PTPX签核: make 05power"

05power:
	cd 05_gate_level_power && pt_shell -f run_ptpx.tcl

# 05worst: 最大翻转用例 (加 -DWORST 编译宏)
05worst:
	$(if $(IVER),\
	  iverilog -g2012 -DWORST -o 05worst.vvp $(05_SRCS) && vvp 05worst.vvp,\
	  vcs -full64 -R -sverilog -timescale=1ns/1ps -debug_access+all -DWORST \
	      -top $(05_TOP) $(05_SRCS) -o 05worst.simv)

wave01:
	@if [ ! -f 01_operand_isolation/oi.vcd ]; then \
	    echo "✗ oi.vcd 不存在：请先 'make 01' 生成"; \
	elif command -v gtkwave >/dev/null 2>&1; then \
	    gtkwave 01_operand_isolation/oi.vcd & \
	else \
	    echo "✗ 未找到 gtkwave，请安装：sudo apt install gtkwave"; \
	fi

clean:
	rm -f *.vvp *.simv *.vcd *.fsdb csrc *.daidir DVEfiles \
	      01_operand_isolation/*.vcd 02_clock_gating/*.vcd 03_fsm_encoding/*.vcd 04_reset_tree/*.vcd 05_gate_level_power/*.vcd \
	      */rpt_*.rpt */power_*.rpt 05_gate_level_power/*.fsdb