// 专题 02: 时钟门控 (Clock Gating) —— 反例
// enable 是深组合逻辑, 直接塞进 if 条件 → DC 仍能抽出 enable 推断 ICG,
// 但复杂组合 enable 直喂 ICG 的 EN 有毛刺风险 (EN 在 CK 下降沿前未稳定 → 门控时钟窄脉冲)。
// 正解见 good_gating.v: 先 assign 出 enable 再打一拍成 enable_reg 喂 ICG。
// 注: DC 并非"拒绝推断", report_clock_gating 的 bad_gating 指"门控会破坏功能/不满足 setup/hold"。
`timescale 1ns/1ps
module bad_gating #(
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
    // 罪魁: enable = cnt_eq_10 & flag_a & flag_b 直接当条件
    always @(posedge clk or negedge rst_n)
    begin
        if (!rst_n)
            q <= 0;
        else if (cnt_eq_10 & flag_a & flag_b)
            q <= d;   // enable 直喂条件, 有毛刺风险 (正解需打一拍, 见 good_gating)
    end
endmodule