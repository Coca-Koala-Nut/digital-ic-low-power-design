// 专题 01 testbench: 功能自检 + dump VCD (供功耗对照)
// good 比 bad 多 1 拍流水延迟 (输入打一拍), tb 各自核对期望值
`timescale 1ns/1ps
module tb_operand_isolation;
    reg         clk = 0, rst_n, en;
    reg  [7:0]  a, b;
    wire [8:0]  sum_bad, sum_good;

    bad_adder  #(.W(8)) u_bad  (.clk(clk),.rst_n(rst_n),.en(en),.a(a),.b(b),.sum(sum_bad));
    good_adder #(.W(8)) u_good (.clk(clk),.rst_n(rst_n),.en(en),.a(a),.b(b),.sum(sum_good));

    always #5 clk = ~clk;
    integer errors = 0;

    // ---- 翻转计数: en=0 期间自动统计, 给出"省电"的量化证据 (无需手动看波形) ----
    // bad: sum 跟随 a/b 狂翻; good: a_reg/b_reg 被钳住, sum 冻结 → 计数差即 α 差
    integer tog_bad = 0, tog_good = 0;
    always @(sum_bad)  if (!en) tog_bad  = tog_bad  + 1;   // en=0 期间 bad 输出每次变化计 1
    always @(sum_good) if (!en) tog_good = tog_good + 1;   // en=0 期间 good 输出应冻结 → ≈0

    initial begin
        $dumpfile("oi.vcd"); $dumpvars(0, tb_operand_isolation);
        en=0; a=0; b=0; rst_n=0;
        #12 rst_n=1;

        // ---- 阶段1: en=0, a/b 每拍狂翻 (bad 白烧功耗, good 输入被钳住) ----
        repeat (6) begin
            @(negedge clk);
            a = $random; b = $random;
            if (sum_good !== 9'd0) begin
                $display("[FAIL] en=0 期间 good 输出非0: %0d", sum_good); errors=errors+1;
            end
        end

        // ---- 阶段2: en=1 采样 ----
        @(negedge clk); en=1; a=8'd12; b=8'd20;
        @(negedge clk);                       // good 采到 12/20; bad 此拍输出 = 上拍 a+b
        // bad: 上一拍(阶段2首拍) a=12,b=20 → bad sum = 32
        if (sum_bad !== (12+20)) begin
            $display("[FAIL] bad sum 期望 %0d 得 %0d", 12+20, sum_bad); errors=errors+1;
        end
        // good: 组合输出 a_reg+b_reg, 此拍 a_reg=12,b_reg=20 → 32
        if (sum_good !== (12+20)) begin
            $display("[FAIL] good sum 期望 %0d 得 %0d", 12+20, sum_good); errors=errors+1;
        end

        // ---- 阶段3: en 再拉 0, a/b 继续翻, good 输出应冻结 ----
        @(negedge clk); en=0; a=8'd200; b=8'd100;
        repeat (4) @(negedge clk) begin a=$random; b=$random; end
        if (sum_good !== (12+20)) begin
            $display("[FAIL] en=0 后 good 应冻结 %0d, 得 %0d", 12+20, sum_good); errors=errors+1;
        end

        // ---- 翻转对照: 自动给出"操作数隔离是否生效"的量化结论 ----
        $display("---- 翻转对照 (en=0 期间 sum 翻转次数) ----");
        $display("    bad_adder  = %0d   ← 跟随 a/b 狂翻, α 白烧", tog_bad);
        $display("    good_adder = %0d   ← ≈0 即输入钳位生效, 动态功耗骤降", tog_good);
        if (tog_good < tog_bad)
            $display("    → good 比 bad 少翻转 %0d 次, 操作数隔离生效", tog_bad - tog_good);
        else
            $display("    → [警告] good 翻转未减少, 隔离未生效");

        if (errors == 0) $display("==== 01 operand isolation: PASS ====");
        else             $display("==== 01 operand isolation: FAIL(%0d) ====", errors);
        $finish;
    end
endmodule