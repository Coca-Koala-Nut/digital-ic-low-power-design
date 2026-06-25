// 专题 02 testbench: 验证 good_gating / gated_reg 功能 + dump VCD 看门控时钟
// 注意: good_gating 的 enable_reg 比 gated_reg 多 1 拍延迟 (打一拍去毛刺的代价)
`timescale 1ns/1ps
module tb_clock_gating;
    reg clk=0, rst_n=0, cnt_eq_10, flag_a, flag_b;
    reg scan_en;            // L3.7: 全局扫描使能, 接 ICG 的 TE
    reg [7:0] d;
    wire [7:0] q_good, q_gated;

    good_gating #(.W(8)) u_good (.clk(clk),.rst_n(rst_n),.d(d),
        .cnt_eq_10(cnt_eq_10),.flag_a(flag_a),.flag_b(flag_b),.q(q_good));

    // 手动 ICG 版: en = cnt_eq_10 & flag_a & flag_b (与 good 同语义, 但零延迟)
    wire en = cnt_eq_10 & flag_a & flag_b;
    gated_reg #(.W(8)) u_gated (.clk(clk),.rst_n(rst_n),.en(en),
        .scan_en(scan_en),.d(d),.q(q_gated));

    always #5 clk = ~clk;
    integer errors=0;

    // ---- 门控证据: 自动统计, 无需手动看波形 ----
    // 正常门控段 (en=0, scan_en=0): 门控时钟 ckg 应停止, q 冻结
    // 扫描段 (scan_en=1): TE 旁路 ICG, 时钟全通, q 每拍翻 (DFT 需要, 见 L3.7)
    integer tog_iso=0, tog_scan=0, ckg_iso=0;
    always @(q_gated) if (!en && !scan_en) tog_iso = tog_iso + 1;
    always @(q_gated) if (scan_en)         tog_scan = tog_scan + 1;
    always @(posedge u_gated.ckg) if (!en && !scan_en) ckg_iso = ckg_iso + 1;

    initial begin
        $dumpfile("cg.vcd"); $dumpvars(0, tb_clock_gating);
        cnt_eq_10=0; flag_a=0; flag_b=0; scan_en=0; d=8'h00;
        #12 rst_n=1;

        // en=0 期间写 d, 两版 q 都应保持 0
        @(negedge clk); d=8'hAB;
        @(negedge clk); d=8'hCD;
        if (q_good!==8'h00)  begin $display("[FAIL] en=0 good q=%h",q_good);  errors++; end
        if (q_gated!==8'h00) begin $display("[FAIL] en=0 gated q=%h",q_gated); errors++; end

        // 拉高 en, d 保持 0x55 多拍, 两版都应采到 0x55
        @(negedge clk); cnt_eq_10=1; flag_a=1; flag_b=1; d=8'h55;
        @(negedge clk);  // gated: en=1 立即门控时钟有效, 采 0x55
        if (q_gated!==8'h55) begin $display("[FAIL] en=1 gated q=%h",q_gated); errors++; end
        @(negedge clk);  // good: enable_reg 此拍=1, 采 0x55
        if (q_good!==8'h55)  begin $display("[FAIL] en=1 good q=%h",q_good);  errors++; end

        // en 拉低, d 保持 0x55 不变 (关键! 否则 good 多吃一拍新值)
        // good 因 enable_reg 滞后, 还会再采一拍 0x55, 然后冻结; gated 立即冻结
        @(negedge clk); cnt_eq_10=0;     // d 仍 0x55
        @(negedge clk);                  // good 吃最后一拍 0x55, 之后冻结
        @(negedge clk);
        if (q_good!==8'h55)  begin $display("[FAIL] en=0 冻结 good q=%h",q_good);  errors++; end
        if (q_gated!==8'h55) begin $display("[FAIL] en=0 冻结 gated q=%h",q_gated); errors++; end

        // ===== L3.7: DFT 扫描模式测试 (scan_en → ICG 的 TE) =====
        // 上面已验证: 正常门控模式 (scan_en=0) en=0 时门控时钟停止, q_gated 冻结在 0x55
        // 现拉 scan_en=1: 扫描模式强制 ICG 透明 (CKG=CK), 时钟全通
        // en 保持 0 (三个 flag 仍为 0), 验证 TE 旁路门控 → FF 每拍仍翻转
        scan_en = 1'b1;            // 进入扫描模式, ICG 透明
        @(negedge clk); d = 8'h11;
        @(negedge clk);            // en=0 但时钟全通 → 采到 0x11
        if (q_gated!==8'h11) begin $display("[FAIL] scan_en=1 en=0 q=%h (应=11)",q_gated); errors++; end
        @(negedge clk); d = 8'h22;
        @(negedge clk);            // 每拍翻转 → 采到 0x22
        if (q_gated!==8'h22) begin $display("[FAIL] scan_en=1 en=0 q=%h (应=22)",q_gated); errors++; end
        // good_gating 无 scan_en 端口, 扫描期间 en=0 仍冻结在 0x55 (对照: 无 TE 的门控测不动)
        if (q_good!==8'h55)  begin $display("[FAIL] scan 期间 good q=%h (应=55)",q_good);  errors++; end

        // ---- 门控证据: 自动给出"时钟门控是否生效"的量化结论 ----
        $display("---- 门控证据 ----");
        $display("    正常门控 (en=0,scan_en=0): gated q 翻转=%0d, 门控时钟上升沿=%0d  ← ≈0 即 ICG 生效, 时钟被掐", tog_iso, ckg_iso);
        $display("    扫描模式 (scan_en=1):       gated q 翻转=%0d  ← >0 即 TE 旁路门控, 时钟全通 (DFT 需要)", tog_scan);
        if (ckg_iso == 0)
            $display("    → 门控时钟在 en=0 期间停止翻转, 无窄脉冲, ICG 干净生效");
        else
            $display("    → [警告] en=0 期间门控时钟仍有上升沿, 检查 ICG/enable 毛刺");

        if (errors==0) $display("==== 02 clock gating: PASS ====");
        else           $display("==== 02 clock gating: FAIL(%0d) ====", errors);
        $finish;
    end
endmodule