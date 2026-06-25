// 专题 04: 复位树 —— reset_synchronizer: 异步复位 + 同步释放 (推荐用于大扇出全局复位)
// 1. 异步复位: rst_n 一拉低立即生效, 不依赖时钟 (上电无时钟也能复位)
// 2. 同步释放: 复位释放经两级同步器, 避免释放沿落在建立/保持窗内造成亚稳态
// 3. 下游 FF 用"异步复位"接同步后的 rst_sync_n: 复位立即生效, 释放对齐时钟
// 4. rst_sync_n 作为"同步后的全局复位"分发, 扇出交给后端复位树综合 (RTS) 均衡
`timescale 1ns/1ps
module reset_synchronizer #(
    parameter W = 8
)(
    input  wire             clk,
    input  wire             async_rst_n,  // 原始异步复位 (来自外部/上电)
    input  wire [W-1:0]     d,
    output wire [W-1:0]     q
);
    // ---- 两级同步器: 异步复位, 同步释放 ----
    reg rst_meta, rst_sync_n;

    always @(posedge clk or negedge async_rst_n)
    begin
        if (!async_rst_n)
            {rst_meta, rst_sync_n} <= 2'b00;            // 异步立即清
        else
            {rst_meta, rst_sync_n} <= {1'b1, rst_meta}; // 同步释放
    end

    // ---- 下游: 异步复位 (接 rst_sync_n), 同步释放 ----
    reg [W-1:0] q_r;

    always @(posedge clk or negedge rst_sync_n)
    begin
        if (!rst_sync_n)
            q_r <= 0;
        else
            q_r <= d;
    end

    assign q = q_r;
endmodule