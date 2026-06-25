// 专题 03: FSM 编码 —— 正解 (gray 编码 + default 兜底)
// gray: 相邻状态只差 1 bit, 状态跳转时翻转位数最少 → 动态功耗最低
// default: 非法态强制回到 IDLE, 防止亚稳态毛刺扩散引发大规模翻转
`timescale 1ns/1ps
module good_fsm (
    input  wire clk,
    input  wire rst_n,
    input  wire start,
    input  wire ack,
    output reg  done
);
    // 沿跳转路径 IDLE→REQ→WAIT→ACT→DONE 选 gray 序列 (相邻差 1 bit)
    // 注: DONE(110)→IDLE(000) 翻 2 bit, 这是 gray 在环路上的固有代价, 工程上接受
    localparam [2:0]
        S_IDLE = 3'b000,
        S_REQ  = 3'b001,
        S_WAIT = 3'b011,
        S_ACT  = 3'b010,
        S_DONE = 3'b110;

    reg [2:0] state, next;

    always @(posedge clk or negedge rst_n)
    begin
        if (!rst_n)
            state <= S_IDLE;
        else
            state <= next;
    end

    always @(*)
    begin
        next = state;                       // 默认自环, 安全兜底
        case (state)
            S_IDLE: next = start ? S_REQ  : S_IDLE;
            S_REQ:  next = ack   ? S_WAIT : S_REQ;
            S_WAIT: next = S_ACT;
            S_ACT:  next = S_DONE;
            S_DONE: next = S_IDLE;
            default: next = S_IDLE;         // ← 兜底: 非法态回到 IDLE
        endcase
    end

    always @(*)
    begin
        done = (state == S_DONE);
    end
endmodule