// 专题 04: 复位树 —— 同步复位
// 复位只在时钟沿生效, 利于 STA (复位路径是普通时序路径), 无异步复位大扇出负载问题
// 缺点: 必须有时钟才能复位; 复位释放要求至少一个完整时钟沿
`timescale 1ns/1ps
module sync_reset #(
    parameter W = 8
)(
    input  wire             clk,
    input  wire             rst_n,      // 同步复位 (低有效)
    input  wire [W-1:0]     d,
    output reg  [W-1:0]     q
);
    always @(posedge clk)          // 注意: 敏感表只有 clk, 没有 rst_n → 同步
    begin
        if (!rst_n)
            q <= 0;
        else
            q <= d;
    end
endmodule