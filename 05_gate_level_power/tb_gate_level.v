// 专题 05: 门级仿真 + 功耗签核波形生成
// DUT 复用 02/good_gating.v (门级仿真时换成综合网表 good_gating.v.syn.v, tb 不用改)
// 用例切换: 默认 TYPICAL; 编译时加 +define+WORST 跑最大翻转
// dump: 默认 VCD; 加 +define+DUMP_FSDB (VCS) dump FSDB 给 PTPX
`timescale 1ns/1ps
module tb_gate_level;
    reg clk=0, rst_n=0, cnt_eq_10, flag_a, flag_b;
    reg [7:0] d;
    wire [7:0] q;

    // RTL 阶段: good_gating; 门级: 把 good_gating.v 换成 good_gating.v.syn.v (同名模块)
    good_gating #(.W(8)) dut (
        .clk(clk), .rst_n(rst_n), .d(d),
        .cnt_eq_10(cnt_eq_10), .flag_a(flag_a), .flag_b(flag_b), .q(q));

    always #5 clk = ~clk;
    integer i;

    // ---- 翻转计数: 量化当前 case 的翻转活动 (TYPICAL 空闲段门控生效 α↓, WORST 拉满 α) ----
    integer tog_q=0;
    always @(q) tog_q = tog_q + 1;

    initial begin
`ifdef DUMP_FSDB
        $fsdbDumpfile("gate_level.fsdb");
        $fsdbDumpvars(0, tb_gate_level, "+all");
`else
        $dumpfile("gate_level.vcd");
        $dumpvars(0, tb_gate_level);
`endif
    end

    initial begin
        cnt_eq_10=0; flag_a=0; flag_b=0; d=8'h00;
        #12 rst_n=1;

`ifdef WORST
        // 最大翻转: d 每拍随机, 使能频繁切, 拉满 α
        for (i=0;i<200;i=i+1) begin
            @(negedge clk);
            d = $random;
            cnt_eq_10 = $random;
            flag_a    = $random;
            flag_b    = $random;
        end
        $display("==== 05 gate-level: WORST done, dump ready ====");
        $display("    q 翻转次数 = %0d  ← 拉满 α, 估功耗上限/IR-Drop 峰值", tog_q);
`else
        // 典型: burst 写一段, 然后空闲 (更接近真实工作模式)
        @(negedge clk); cnt_eq_10=1; flag_a=1; flag_b=1;
        for (i=0;i<16;i=i+1) @(negedge clk) d = i*8 + 3;
        @(negedge clk); cnt_eq_10=0; flag_a=0; flag_b=0; // 空闲, 门控生效
        repeat (40) @(negedge clk);
        $display("==== 05 gate-level: TYPICAL done, dump ready ====");
        $display("    q 翻转次数 = %0d  ← 空闲段门控生效, α 大幅下降 (对照 WORST)", tog_q);
`endif
        $finish;
    end
endmodule