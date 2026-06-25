// 专题 02: 手动例化 ICG (硬核操作)
// 适用: 关键大模块 (SRAM 接口 / CPU 核) 顶层直接控制时钟, 不靠 DC 自动推断
// 行为级仿真模型: 锁存器型 ICG (EN 在 CK 低电平期间被采样, 输出无毛刺时钟)
// 流片: 把 icg_cell 替换为工艺库 CKLNQ / CKGTE, 并 set_dont_touch 防被拍平
`timescale 1ns/1ps

// 集成时钟门控行为模型 (latch-based, 负电平采样 EN)
// 带 TE(test enable): 扫描模式 scan_en=1 强制透明 CKG=CK, DFT 移位时钟全通 (L3.7)
module icg_cell (
    input  wire CK,       // 原始时钟
    input  wire EN,       // 使能 (需在 CK 下降沿前稳定)
    input  wire scan_en,  // 测试使能: =1 时强制 CKG=CK, 时钟全通 (DFT 扫描移位)
    output wire CKG       // 门控时钟
);
`ifdef SYNTHESIS
    // 综合阶段: 例化库单元, TE 接全局 scan_en (扫描时强制透明, L3.7)
    // 例 (TSMC): CKLNQTE_1 u (.TE(scan_en), .CK(CK), .E(EN), .Q(CKG));
    // CKLNQ = 带 test-enable 的负使能 ICG; 量产用 CKGTE
`else
    reg en_lat;
    // CK=低时透明 (跟随 EN), CK=高时锁存 → 输出 CK&en_lat 在高电平段无毛刺
    always @(*)
    begin
        if (!CK)
            en_lat = EN;
    end
    // TE 语义: scan_en=1 强制透明 CKG=CK, 时钟全通 (与 EN 无关); =0 走正常门控
    assign CKG = scan_en ? CK : (CK & en_lat);
`endif
endmodule