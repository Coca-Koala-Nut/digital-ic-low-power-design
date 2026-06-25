// 专题 04 testbench: 验证两种复位的复位/释放行为 + dump VCD
// sync_reset: 同步复位 (需时钟)
// reset_synchronizer: 异步复位(立即) + 同步释放(2 拍)
`timescale 1ns/1ps
module tb_reset_tree;
    reg clk=0, rst_n, async_rst_n;
    reg [7:0] d;
    wire [7:0] q_sync, q_async;

    sync_reset          u_sync  (.clk(clk),.rst_n(rst_n),.d(d),.q(q_sync));
    reset_synchronizer  u_async (.clk(clk),.async_rst_n(async_rst_n),.d(d),.q(q_async));

    always #5 clk = ~clk;
    integer errors=0;

    initial begin
        $dumpfile("rst.vcd"); $dumpvars(0, tb_reset_tree);
        d=8'h00; rst_n=0; async_rst_n=0;
        // 复位期间 (已过若干时钟沿): 两版都应为 0
        #23 d=8'h3C;
        if (q_sync!==8'h00)  begin $display("[FAIL] sync 复位期 q=%h",q_sync); errors++; end
        if (q_async!==8'h00) begin $display("[FAIL] async 复位期 q=%h",q_async); errors++; end

        // 释放: d 保持 0x7A, 等足够时钟沿让 async 两级同步器释放
        @(negedge clk); rst_n=1; async_rst_n=1; d=8'h7A;
        @(negedge clk);   // P1: sync 采到 0x7A; async rst_meta=1, rst_sync_n 仍 0
        @(negedge clk);   // P2: async rst_sync_n=1, q_async 采到 0x7A
        if (q_sync!==8'h7A)  begin $display("[FAIL] sync 释放后 q=%h 期望 7A",q_sync); errors++; end
        if (q_async!==8'h7A) begin $display("[FAIL] async 释放后 q=%h 期望 7A",q_async); errors++; end

        // 中途异步复位: 无需等时钟, rst_sync_n 立即清 0 → q_async 立即归零
        #2 async_rst_n=0; rst_n=0;
        #1 if (q_async!==8'h00) begin $display("[FAIL] async 即时复位 q=%h",q_async); errors++; end

        // 再次释放, d=0x55
        @(negedge clk); async_rst_n=1; rst_n=1; d=8'h55;
        @(negedge clk);
        @(negedge clk);   // 两拍后 async 释放
        if (q_async!==8'h55) begin $display("[FAIL] async 二次释放 q=%h 期望 55",q_async); errors++; end

        // ---- 复位树结论摘要 (功能自检已覆盖, 此处显式量化关键特性) ----
        $display("---- 复位树结论 ----");
        $display("    同步复位 (sync_reset):        复位只在时钟沿生效, 利于 STA");
        $display("    异步复位+同步释放 (2级同步器): 复位立即生效(不等时钟), 释放经 2 拍同步 → 无亚稳态");
        $display("    → 大扇出全局复位用'异步复位+同步释放', 扇出交 RTS 均衡, 关联 IR-Drop");

        if (errors==0) $display("==== 04 reset tree: PASS ====");
        else           $display("==== 04 reset tree: FAIL(%0d) ====", errors);
        $finish;
    end
endmodule