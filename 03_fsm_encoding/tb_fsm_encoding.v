// 专题 03 testbench: 同一激励跑 bad/good, 自检 done 时序一致
// 路径 IDLE→REQ→WAIT→ACT→DONE 需要 4 个有效 posedge (start 1, ack 1, 自动 2)
`timescale 1ns/1ps
module tb_fsm_encoding;
    reg clk=0, rst_n=0, start, ack;
    wire done_bad, done_good;

    bad_fsm  u_bad  (.clk(clk),.rst_n(rst_n),.start(start),.ack(ack),.done(done_bad));
    good_fsm u_good (.clk(clk),.rst_n(rst_n),.start(start),.ack(ack),.done(done_good));

    always #5 clk = ~clk;
    integer errors=0;

    // ---- 翻转证据: 累计 state 寄存器每次跳转翻转的 bit 数 ----
    // bad=one-hot(5bit, 跳转翻2bit), good=gray(3bit, 相邻翻1bit)
    function integer pc5(input [4:0] x); integer i; begin pc5=0; for(i=0;i<5;i=i+1) pc5=pc5+x[i]; end endfunction
    function integer pc3(input [2:0] x); integer i; begin pc3=0; for(i=0;i<3;i=i+1) pc3=pc3+x[i]; end endfunction
    reg [4:0] bad_prev;  reg [2:0] good_prev;
    integer tog_bad=0, tog_good=0;
    always @(u_bad.state)  if (rst_n) begin tog_bad  = tog_bad  + pc5(u_bad.state  ^ bad_prev);  bad_prev  = u_bad.state;  end
    always @(u_good.state) if (rst_n) begin tog_good = tog_good + pc3(u_good.state ^ good_prev); good_prev = u_good.state; end

    task chk(input exp, input [127:0] tag);
        begin
            #1; // 等组合稳定
            if (done_bad!==exp || done_good!==exp) begin
                $display("[FAIL] %0s: bad=%b good=%b 期望=%b", tag, done_bad, done_good, exp);
                errors=errors+1;
            end
        end
    endtask

    initial begin
        $dumpfile("fsm.vcd"); $dumpvars(0, tb_fsm_encoding);
        bad_prev=5'b00001; good_prev=3'b000;   // IDLE 初值, 避免首拍误计
        start=0; ack=0;
        #12 rst_n=1;
        @(negedge clk); start=1;            // P1: IDLE→REQ
        @(negedge clk); start=0; ack=1;     // P2: REQ→WAIT
        @(negedge clk); ack=0;              // P3: WAIT→ACT
        @(negedge clk);                     // P4: ACT→DONE
        chk(1'b1, "DONE");
        @(negedge clk);                     // P5: DONE→IDLE
        chk(1'b0, "back IDLE");

        // ---- 翻转证据: 自动给出"gray vs one-hot 翻转率"的量化结论 ----
        $display("---- 状态翻转对照 (环路 IDLE→REQ→WAIT→ACT→DONE→IDLE 累计翻转 bit) ----");
        $display("    bad  (one-hot 5bit) = %0d bit  ← 每跳转翻 2 bit, 翻转率高", tog_bad);
        $display("    good (gray     3bit) = %0d bit  ← 相邻态翻 1 bit, 动态功耗最低", tog_good);
        if (tog_good < tog_bad)
            $display("    → good 比 bad 少翻转 %0d bit, gray 编码低功耗生效", tog_bad - tog_good);
        else
            $display("    → [警告] gray 翻转未减少, 检查编码");

        if (errors==0) $display("==== 03 fsm encoding: PASS ====");
        else           $display("==== 03 fsm encoding: FAIL(%0d) ====", errors);
        $finish;
    end
endmodule