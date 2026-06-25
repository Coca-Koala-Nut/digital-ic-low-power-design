// 专题 03: FSM 编码 —— 反例 (one-hot, 无 default 兜底)
// one-hot 译码快、组合逻辑浅, 但每次状态跳转翻转的 bit 多, 翻转率高 → 不利低功耗
// 且缺 default: 一旦进入非法态 (亚稳态/毛刺), 行为不可预测, 组合输出毛刺可能反向拉动大规模翻转
`timescale 1ns/1ps
module bad_fsm (
    input  wire clk,
    input  wire rst_n,
    input  wire start,
    input  wire ack,
    output reg  done
);
    localparam [4:0]
        S_IDLE = 5'b00001,
        S_REQ  = 5'b00010,
        S_WAIT = 5'b00100,
        S_ACT  = 5'b01000,
        S_DONE = 5'b10000;

    reg [4:0] state, next;

    always @(posedge clk or negedge rst_n)
    begin
        if (!rst_n)
            state <= S_IDLE;
        else
            state <= next;
    end

    always @(*)
    begin
        // 没有统一 default, case 外的非法态 next 保持不定 → 综合默认 full_case 可能丢逻辑
        case (state)
            S_IDLE: next = start ? S_REQ  : S_IDLE;
            S_REQ:  next = ack   ? S_WAIT : S_REQ;
            S_WAIT: next = S_ACT;
            S_ACT:  next = S_DONE;
            S_DONE: next = S_IDLE;
            // 缺 default ← 低功耗大忌
        endcase
    end

    always @(*)
    begin
        done = (state == S_DONE);
    end
endmodule