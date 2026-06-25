// 专题 01: 操作数隔离 (Operand Isolation) —— 正解
// 思路: en=0 时把加法器"输入"钳住保持, 让运算单元输入不翻, 动态功耗骤降
// (输出选通钳位是另一种等价手法, 见 NOTES.md)
`timescale 1ns/1ps
module good_adder #(
    parameter W = 8
)(
    input  wire             clk,
    input  wire             rst_n,
    input  wire             en,
    input  wire [W-1:0]     a,
    input  wire [W-1:0]     b,
    output wire [W:0]       sum
);
    reg [W-1:0] a_reg, b_reg;

    // 复位归零; en=1 采样, en=0 保持 → 加法器输入恒定不翻 (operand isolation 核心)
    always @(posedge clk or negedge rst_n)
    begin
        if (!rst_n)
        begin
            a_reg <= 0;
            b_reg <= 0;
        end
        else if (en)
        begin
            a_reg <= a;
            b_reg <= b;
        end
        // else: 保持
    end

    // 加法器是纯组合, 但其输入被钳住, en=0 期间不产生翻转
    assign sum = a_reg + b_reg;
endmodule