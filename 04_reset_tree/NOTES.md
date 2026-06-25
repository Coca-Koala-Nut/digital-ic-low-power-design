# 专题 04 · 复位树与全局信号"软处理"

## 全局复位为什么是低功耗/可靠性大坑
全局复位信号负载巨大、遍布全片, 且**通常不门控**。
单一复位翻转时, 整颗芯片内部节点同时翻转 →:
- **di/dt 过大**: 瞬间电流变化引发电源网络噪声
- **IR-Drop**: 动态压降, 可能导致功能错误甚至触发电源钳位
- 若用异步复位, 大扇出 + 异步路径, 释放沿还可能造成亚稳态

## 三种复位策略
| 策略 | 复位生效 | 释放 | 低功耗/可靠性 |
|---|---|---|---|
| 纯异步复位 | 立即 (无时钟) | 异步释放 → **亚稳态风险** | 大扇出 di/dt 大, 不推荐做全局 |
| 纯同步复位 (`sync_reset.v`) | 需时钟 | 同步, 安全 | 利于 STA, 但上电无时钟无法复位 |
| **异步复位+同步释放** (`reset_synchronizer.v`) | 立即 | 两级同步器 | **推荐**: 兼顾上电与安全 |

## 异步复位 + 同步释放 (推荐) 要点
```verilog
always @(posedge clk or negedge async_rst_n)
    if (!async_rst_n) {rst_meta, rst_sync_n} <= 2'b00;   // 异步清: 立即
    else              {rst_meta, rst_sync_n} <= {1'b1, rst_meta}; // 同步释: 两级
```
- 复位**生效**走异步 (上电没时钟也能复位)。
- 复位**释放**走两级同步器, 保证释放沿对齐时钟, 无亚稳态。
- 产出的 `rst_sync_n` 当成**同步复位**分发给全片, 而不是把异步复位直接拉到每个 FF。

## 工程落地 (降低 di/dt / IR-Drop)
1. **不要**把单一异步复位直接接海量 FF 的异步复位端。
2. 复位扇出交给**后端复位树综合 (RTS, 部分工具复用 CTS 引擎) 做平衡**, 让复位像时钟树一样分级缓冲, 避免单点翻转瞬间拉全片。注意 RTS 是复位树综合, 与时钟树综合 CTS 是两类树, 别混称。
3. 复用现有 **ICG / buffer 单元** 管理复位扇出, 而不是用一个超大 buffer。
4. 必要时分段复位 (per-domain reset), 让不同子模块复位释放错峰, 削平电流尖峰。
5. 签核阶段用 **IR-Drop 分析** (Redhawk / Voltus) 跑复位瞬间的动态压降, 确认不违规。

## DC/PT 功耗对照
`04_reset_tree/run_power.tcl` 用 DC 对比同步/异步复位释放的功耗。运行前请先按 README.md「工艺库占位符配置」把里面的 `your_std_cell.db` 换成真实 PDK 的 `.db`，否则 DC 综合会失败。

## STA 区别
- 同步复位: 复位路径是**普通时序路径**, 正常约束 `set_input_delay` / 时钟周期即可。
- 异步复位: 释放路径要约束 `set_false_path` / `recovery` + `removal` 检查:
```tcl
# DC/PT: 异步复位 recovery/removal 检查
set_min_delay ... ; # removal
set_max_delay ... ; # recovery
```

## 跑仿真
```bash
make 04
iverilog -g2012 -o rst.vvp sync_reset.v reset_synchronizer.v tb_reset_tree.v && vvp rst.vvp
```
VCD 观察: 异步复位 `async_rst_n=0` 瞬间 `q_async` 立即归零 (不等时钟), 验证即时生效。

## 思考题
1. 为什么"异步复位 + 异步释放"会有亚稳态风险, 而"异步复位 + 同步释放"就没有? (释放沿若落在建立/保持窗内 → 亚稳态; 同步器让释放对齐时钟沿)
2. 全片用同一个异步复位大扇出, 复位瞬间为什么比正常翻转更伤 IR-Drop? (所有 FF 同时在同一 ns 内翻转, di/dt 峰值远高于正常分散翻转)