# 专题 03 · FSM 编码与低功耗

## 三种编码对比
| 编码 | 位宽 (5态) | 单次跳转翻转 bit | 译码逻辑 | 低功耗? |
|---|---|---|---|---|
| one-hot | 5 | 多 (1→0, 0→1 各一位) | 最浅 | ✗ 翻转率高 |
| binary | 3 | 1~2 | 中 | △ |
| **gray** | 3 | **相邻态 1 bit** | 中 | **✓ 首选** |

**结论**: 低功耗目标明确时选 **gray** (或低翻转热独码)。one-hot 只在"在乎面积换速度、不在乎功耗"时用。

## default 兜底为什么是低功耗问题
综合工具默认假设 FSM 走不到非法态 (full_case), 会删掉对非法态的处理。
一旦上电亚稳态/毛刺把状态寄存器推进非法态:
- 次态逻辑 `next` 进入不定值 → 驱动下游大量组合逻辑同时翻转
- 输出 `done` 等出现毛刺 → 反向扇出更大

→ **瞬间大规模动态翻转 + di/dt 风险**。`default: next = S_IDLE;` 是兜底, 把非法态拉回已知态。

## DC 综合脚本
> 运行前请先按 README.md「工艺库占位符配置」把 `run_power.tcl` 里的 `your_std_cell.db` 换成真实 PDK 的 `.db`，否则 DC 综合会失败。

```tcl
# 指定 FSM 用 gray 编码 (覆盖 RTL 里的 localparam 也行, 这里是让工具重编码)
set_fsm_encoding -type gray [find / -hierarchy -design good_fsm]
# 反向约束: 强制 case 完整, 防止 full_case 误删 default 逻辑
// RTL 里写 default 即可; 若用 //synopsys full_case 则必须配 default
```
> 警告: 滥用 `//synopsys full_case` / `parallel_case` 是经典坑——它告诉工具"别管未列状态",
> 等于主动放弃 default 保护。低功耗工程里**不要写这两个指令**, 用显式 default。

## 跑仿真
```bash
make 03
iverilog -g2012 -o fsm.vvp bad_fsm.v good_fsm.v tb_fsm_encoding.v && vvp fsm.vvp
```

## 对照综合报告
`report_power` 分组看 FSM 寄存器组的 internal switching power: gray 版应明显低于 one-hot。
VCD 反标 (专题 05) 后看 `state` 信号每周期翻转位数。

## 思考题
1. 本例 gray 编码 DONE(110)→IDLE(000) 翻 2 bit, 能否重排编码让环路上所有跳转都 1 bit? (5 态环路不存在完美 gray 环, 这是数学限制)
2. 为什么 binary 不如 gray 省电, 尽管位宽相同? (相邻态可能翻多 bit, 如 011→100 翻 3 bit)