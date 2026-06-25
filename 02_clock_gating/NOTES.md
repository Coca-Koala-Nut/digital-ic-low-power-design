# 专题 02 · 时钟门控 (Clock Gating)

## 为什么门控最值钱
时钟树功耗常占整片 30%~50%。FF 输入用 Mux 挡住数据, 时钟仍在每个沿翻转 FF → 只省了数据翻转, 没省时钟翻转。
**ICG (Integrated Clock Gating)** 直接把时钟在 enable=0 时掐掉, FF 完全不翻, 省得最彻底。

## 黄金编码模板 (DC 可推断 ICG)
```verilog
always @(posedge clk or negedge rst_n)
    if (!rst_n)        q <= '0;
    else if (enable)   q <= d;     // 黄金模板本身就能推断 ICG
```
**要点**: `if(enable) q<=d;` 本身 DC 就能推断 ICG——复杂组合 enable (如 `(cnt==10)&flag_a&flag_b`)
DC 也能抽出 enable 喂 ICG 的 EN, 并非"拒绝推断"。但复杂 enable 直喂 EN 有**毛刺风险** (EN 在 CK 下降沿前未稳定 → 门控时钟窄脉冲)。
正解: 先 `assign enable = ...;` 再 **打一拍** `enable_reg`, 用 `enable_reg` 作条件。
- 打一拍消除毛刺, 满足 ICG 对 EN 的 setup/hold (EN 必须在 CK 下降沿前稳定)。打拍是为去毛刺, 不是为"让 DC 肯推断"。
- `report_clock_gating` 的 bad_gating 指"门控会破坏功能 / 不满足 setup/hold", 不是"enable 复杂就拒绝"。
- 代价: 多 1 拍延迟, 纳入时序预算。

## 三个文件
| 文件 | 说明 |
|---|---|
| `bad_gating.v` | enable 深组合直塞 if → 有毛刺风险, 非干净 ICG 使能 |
| `good_gating.v` | enable 打一拍成干净信号 → ICG EN 无毛刺 (黄金模板) |
| `icg_cell.v` | 手动例化 ICG 行为模型 (latch-based); 带 scan_en/TE (见手册 L3.7); 流片换库单元 |
| `gated_reg.v` | `gated_reg` 封装: 例化 icg_cell 并包寄存器组; 带 scan_en/TE 透传; 流片换库单元 |

## DC 综合脚本
> 运行前请先按 README.md「工艺库占位符配置」把 `run_power.tcl` 里的 `your_std_cell.db` 换成真实 PDK 的 `.db`，否则 DC 综合会失败。

```tcl
# 开启自动 ICG 插入 (默认对带使能的 FF)
insert_clock_gating -global
# 或对指定时钟域
insert_clock_gating [get_clocks clk]
# 强制只用集成门控单元 (而非与门), 防止毛刺时钟
set_clock_gating_style -positive_edge_logic integrated -negative_edge_logic integrated

# 手动 ICG 防被优化拍平
set_dont_touch [get_cells u_gated/u_icg]

# 报告门控覆盖率 (gated FF / total FF)
report_clock_gating
```
看 `report_clock_gating`: good_gating 应出现 ICG cell (如 `CKLNQ*` / `CKGTE*`), bad_gating 只有 Mux。

## 手动 ICG 的三个坑
1. **dont_touch**: 手动例化的 ICG 必须设, 否则 DC 可能把门控逻辑拍平重构成 Mux, 门控失效。
2. **库单元替换**: `icg_cell.v` 里是行为级锁存模型, 流片前必须替换成工艺库 `CKLNQ`/`CKGTE`,
   否则综合出的 latch 时序不可控。`ifdef SYNTHESIS` 段留了替换位置。
3. **TE 接 scan_en (DFT)**: ICG 库单元带 TE (test enable) 引脚, 扫描模式 `scan_en=1` 时强制 ICG 透明
   (CKG=CK, 时钟全通), 否则扫描移位会因时钟被掐而死锁。`icg_cell.v` 的 icg_cell 已加 `scan_en` 端口,
   SYNTHESIS 段 TE 接 `scan_en` (详见手册 L3.7 低功耗与 DFT 的冲突)。

## 跑仿真
```bash
make 02
# 手动:
iverilog -g2012 -o cg.vvp bad_gating.v good_gating.v icg_cell.v gated_reg.v tb_clock_gating.v && vvp cg.vvp
```
VCD 里观察 `u_gated/ckg`: en=0 时门控时钟应停止翻转。

## 思考题
1. enable 打一拍是为了"让 DC 肯推断 ICG"吗? 真正原因是什么? (非也——黄金模板本身就能推断; 打拍是为消除 EN 毛刺 + 满足 ICG setup/hold, 否则门控时钟出现窄脉冲)
2. `set_clock_gating_style -minimum_bitwidth N` 是干嘛的? 为什么小位宽 FF 不值得门控?