# 专题 01 · 操作数隔离 (Operand Isolation)

## 核心问题
模块使能无效时, 数据通路仍在翻转 → 动态功耗 `P = α·C·V²·f` 里的翻转率 `α` 白白为 1。

## 反例 vs 正解
| | `bad_adder.v` | `good_adder.v` |
|---|---|---|
| en=0 时加法器输入 | 跟随 a/b 每拍翻 | **被锁存保持**, 恒定不翻 |
| 手法 | 无隔离 | **输入端锁存钳位** (operand isolation) |
| 动态功耗 | 高 | en=0 期间加法器翻转率≈0 |

> 另一种等价手法是**输出选通钳位**: `assign sum = en ? a+b : '0;` —— 让加法器输出被钳到常数,
> 但加法器内部节点仍可能翻, **不如输入钳位彻底**。输入钳位是首选。

## RTL 要点
- 把"使能无效时保持"写在**寄存器输入端**, 而不是输出端 mux。
- 综合时寄存器使能天然能被 DC 识别为时钟门控 (见专题 02), 二者配合效果最佳。

## DC 综合约束
> 运行前请先按 README.md「工艺库占位符配置」把 `run_power.tcl` 里的 `your_std_cell.db` 换成真实 PDK 的 `.db`，否则 DC 综合会失败。

```tcl
# 让 DC 自动在模块边界插入 operand isolation (enable 无效时钳住数据)
set_operand_isolation \
    -on [get_cells u_adder] \
    -isolation_type low_power \
    -isolation_signal [get_ports en] \
    -isolation_location input
# 查看是否生效
report_operand_isolation
```
若手动 RTL 已做了输入钳位 (本例 good_adder), 则无需再 set_operand_isolation, 避免重复插入。

## 跑仿真
```bash
make 01            # iverilog 优先, 无则提示用 VCS
# 或手动:
iverilog -g2012 -o oi.vvp bad_adder.v good_adder.v tb_operand_isolation.v && vvp oi.vvp
```

## 对照综合报告
DC `report_power` 里看 good_adder 在 en=0 场景下的 internal switching power 是否≈0;
`report_operating_conditions` 结合 VCD 反标 (专题 05) 看 α 是否归零。

## 思考题
1. 为什么输出 mux 钳位 (`assign sum = en ? a+b : 0`) 不如输入钳位省电?
2. 如果 a/b 本身来自上游被门控的寄存器, 还需要再做 operand isolation 吗?