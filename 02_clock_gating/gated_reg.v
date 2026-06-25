// 用手动 ICG 包一个门控寄存器组
module gated_reg #(
    parameter W = 8
)(
    input  wire             clk,
    input  wire             rst_n,
    input  wire             en,
    input  wire             scan_en,   // 测试使能, 透传给 ICG 的 TE (L3.7)
    input  wire [W-1:0]     d,
    output reg  [W-1:0]     q
);
    wire ckg;
    icg_cell u_icg (.CK(clk), .EN(en), .scan_en(scan_en), .CKG(ckg));   // ← set_dont_touch u_icg

    always @(posedge ckg or negedge rst_n)
    begin
        if (!rst_n)
            q <= 0;
        else
            q <= d;
    end
endmodule