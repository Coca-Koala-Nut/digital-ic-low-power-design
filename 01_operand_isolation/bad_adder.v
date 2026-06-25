// 专题 01: 操作数隔离 (Operand Isolation) —— 反例
// 模块无效(en=0)时, a/b 仍每拍翻转, 加法器全跟着翻 → 动态功耗白烧
`timescale 1ns/1ps
module bad_adder #(
    parameter W = 8
)(
    input  wire             clk,
    input  wire             rst_n,
    input  wire             en,      // 模块使能 (本例完全没用到 → 罪魁)
    input  wire [W-1:0]     a,
    input  wire [W-1:0]     b,
    output reg  [W:0]       sum      // 注意位宽 W+1
);
    // 无论 en 如何, 加法器每拍都算 a+b, 输入一变输出就翻
    always @(posedge clk or negedge rst_n)
    begin
        if (!rst_n)
            sum <= 0;
        else
            sum <= a + b;
    end
endmodule