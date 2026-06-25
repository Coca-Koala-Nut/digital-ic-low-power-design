// 专题 02: 时钟门控 (Clock Gating) —— 正解 (黄金 ICG 模板)
// 1. enable 先用组合逻辑算出
// 2. 打一拍成干净 enable_reg (glitch-free, 满足 ICG setup/hold)
// 3. enable_reg 直接作 FF 使能 → DC 推断集成时钟门控单元 ICG
//    (黄金模板 if(enable) q<=d 本身就能推断; 打一拍是为消除 EN 毛刺 + 满足 ICG setup/hold, 非为"让DC肯推断")
// 注意: enable_reg 比 bad 多 1 拍延迟, 设计时纳入时序预算
`timescale 1ns/1ps
module good_gating #(
    parameter W = 8
)(
    input  wire             clk,
    input  wire             rst_n,
    input  wire [W-1:0]     d,
    input  wire             cnt_eq_10,
    input  wire             flag_a,
    input  wire             flag_b,
    output reg  [W-1:0]     q
);
    wire enable;
    reg  enable_reg;

    assign enable = cnt_eq_10 & flag_a & flag_b;

    // 打一拍: 让 enable 在时钟沿前已稳定, 无毛刺, 满足 ICG 对 EN 的 setup/hold
    always @(posedge clk or negedge rst_n)
    begin
        if (!rst_n)
            enable_reg <= 1'b0;
        else
            enable_reg <= enable;
    end

    // enable_reg 直接作条件 → ICG
    always @(posedge clk or negedge rst_n)
    begin
        if (!rst_n)
            q <= 0;
        else if (enable_reg)
            q <= d;
    end
endmodule