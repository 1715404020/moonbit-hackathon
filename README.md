# MBT DataKit — MoonBit 数据清洗与脱敏工具包

[![CI](https://github.com/1715404020/moonbit-hackathon/actions/workflows/ci.yml/badge.svg)](https://github.com/1715404020/moonbit-hackathon/actions/workflows/ci.yml)

MBT DataKit 是一个纯 MoonBit 实现的数据处理基础库，面向「读取 → 清洗 → 校验 → 脱敏 → 输出」链路。
所有函数不依赖外部运行时，可编译为 wasm / wasm-gc，适合浏览器、CLI 与边缘环境复用。

**本项目的核心是脱敏层**：把敏感数据从导出文件、样本数据和对外报表中安全移除，并且**能够证明真的移除了**
——而不是调完掩码函数就以为安全。脱敏相关代码占源码约 52%。

> 本仓库参加 2026 MoonBit 国产基础软件开源大赛·12 月黑客松。
> 项目申报书见 [`项目申报书.md`](./项目申报书.md)；含初审回应第 8 节的详细版见 [`申报书.md`](./申报书.md)；
> 与 `moon-csv-lite` 的复用关系与本轮新增工作说明见 [`复审说明_第二轮_复用说明与脱敏扩展.md`](./复审说明_第二轮_复用说明与脱敏扩展.md)。

## 模块一览

| 模块 | 文件 | 功能 |
|---|---|---|
| CSV | `csv.mbt` | 按 RFC 4180 解析（引号转义、字段内换行）、序列化回 CSV |
| 文本 | `text.mbt` | 去空白、按单/多字符分隔、多空白折叠、行切分 |
| 校验 | `schema.mbt` | 行宽（列数不齐）+ 按列约束（必填 / 整数 / 任意），返回带行号的错误清单 |
| 脱敏器 | `mask.mbt` | 手机号 / 身份证号 / 邮箱 / 姓名 / 银行卡 / IPv4 / 护照号 / 车牌 / 地址掩码 |
| 格式判定 | `mask_formats.mbt` | 判断单元格是否真的是手机号 / 身份证 / 邮箱 / 银行卡 / IPv4 / 车牌 / 护照号；身份证校验位（GB 11643-1999）、银行卡 Luhn 校验、身份证区划编码（GB/T 2260）校验、三合一强校验 `is_cn_id_card_strong` |
| 脱敏策略 | `mask_policy.mbt` | 列 → 规则绑定、批量应用、strict/lenient 模式、逐列审计报告（不含原值） |
| 令牌化 | `mask_token.mbt` | 可逆脱敏：同值同令牌、`apply` 替换、`restore` 还原，适合分组与对账；`to_json` / `from_json` 可持久化映射供事后核对 |
| 统计 | `stats.mbt` | 均值、中位数、分位数（线性插值）、极值、总和、总体标准差 |

## 使用示例

### 基础用法

```moonbit
let table = parse_csv("name,phone\n郭隆隆,13812345678\n")
let masked = mask_column(table, "phone", mask_phone)   // 138****5678
let schema = Schema::new([Column::new("name", col_required())])
let problems = schema.validate(masked)                  // 带行号的错误列表
```

`RowError::row()` 返回**源文件物理行号，表头计为第 1 行**；表头级问题（如缺列）返回 `0`。行宽不齐的行会额外产生一条 `column == ""` 的错误，消息形如 `row has 3 cells but header declares 2`。

### 可审计的脱敏（推荐）

```moonbit
let policy = MaskPolicy::new([
  MaskRule::new("phone", "mobile", is_cn_mobile, mask_phone),
  MaskRule::new("card",  "bank",   is_bank_card, mask_bank_card),
]).with_strict()

let outcome = policy.apply(table)
let masked_table = outcome.table()          // 已脱敏的表
let clean = outcome.is_clean()              // false：存在格式不符或缺失的列
let report = outcome.report_markdown()      // 审计表：masked / blank / invalid / missing
```

`strict` 模式下，**校验器判定不符的单元格保持原值不动**并计入 `invalid`，调用方据此可以拒绝交付；
默认的 lenient 模式仍会掩码，但同样记录不符数量。两种模式下审计报告都只含计数，不出现任何原值。

### 可逆脱敏（需要分组或对账时）

```moonbit
let tokens = TokenMap::from_column("PHONE", table, "phone")
let tokenized = tokens.apply(table, "phone")   // 13812345678 -> PHONE-1
// 同一个号码在所有行都是 PHONE-1，所以 GROUP BY 仍然成立
let restored = tokens.restore(tokenized, "phone")  // 还原
let report = tokens.report_markdown()          // 只有前缀与去重数量，无原值
// 需要跨批次对账时，可以把映射落成 JSON 文件随行带走（含原值，按敏感数据保管）
let json = tokens.to_json()
let tokens2 = TokenMap::from_json(json)        // 从文件恢复映射
```

## 已知限制

- `mask_column` 在列名不存在时**静默返回原表**。需要感知这一点时请改用 `MaskPolicy::apply`，它会把该列记为 `missing`。
- `is_cn_id_card` / `is_bank_card` 只校验形态。需要拒绝录入笔误时改用 `is_cn_id_card_checksum`（GB 11643-1999 校验位）或 `is_bank_card_luhn`（Luhn 校验）。
- `mask_*` 系列是**不可逆**掩码；需要保留可还原能力时改用 `TokenMap`（可逆令牌化）。两者都不做加密替换。

## 可运行示例

```bash
moon run examples/masking
```

会依次打印：原始数据 → 结构校验（带源文件行号）→ 严格脱敏与审计表 → 令牌化 → 还原。
示例用的是一份故意弄脏的 CSV（重复手机号、`n/a` 占位符、校验位错误的身份证号、少一列的脏行），
报告内容由 `demo_test.mbt` 的 4 个测试锁定，所以不会随代码漂移。
实际输出（CI 每次都会执行，输出与下面一致）：

```text
# 1. 原始数据
姓名,手机号,身份证号
郭隆隆,13812345678,11010519491231002X
李四,13900001111,123456199001011233
王五,n/a,123456199001011234
赵六,13812345678

# 2. 结构校验
问题数：1
- 第 5 行，列「」：row has 2 cells but header declares 3

# 3. 严格脱敏（格式不符则保持原值）
姓名,手机号,身份证号
郭隆隆,138****5678,110105**********2X
李四,139****1111,123456**********33
王五,n/a,123456199001011234
赵六,138****5678
# Masking report
| column | rule | masked | blank | invalid | status |
| --- | --- | --- | --- | --- | --- |
| 手机号 | mobile | 3 | 0 | 1 | invalid values |
| 身份证号 | id-card | 2 | 1 | 1 | invalid values |
全部合规：否

# 4. 令牌化（可逆，同值同令牌）
姓名,手机号,身份证号
郭隆隆,PHONE-1,11010519491231002X
李四,PHONE-2,123456199001011233
王五,PHONE-3,123456199001011234
赵六,PHONE-1

# 5. 还原
姓名,手机号,身份证号
郭隆隆,13812345678,11010519491231002X
李四,13900001111,123456199001011233
王五,n/a,123456199001011234
赵六,13812345678
```

两个细节值得注意：**王五的身份证号校验位错误，严格模式下保持原值不动**（而不是掩码后假装安全）；
**郭隆隆和赵六的手机号相同，拿到同一个 `PHONE-1`**，所以脱敏后仍能按人分组。

## 本地开发

```bash
moon test    # 54 个测试全部通过
moon build   # 构建
```

CI 在每次 push / PR 时执行 `moon test` 与 `moon build`（见 `.github/workflows/ci.yml`）。

## 与 moon-csv-lite、NyaCSV 的关系

**本项目不声称在 CSV 编解码、清洗、Schema 校验、统计四组能力上的原创性。**
这些能力已被 [`moon-csv-lite`](https://github.com/clhhhhhh/moon-csv-lite)（MIT）与
`moonbit-community/NyaCSV` 更完整地覆盖——`moon-csv-lite` 另有质量门、漂移检测、图表预览、
HTML 导出与 CLI，本项目均无。

本项目的差异化部分是**脱敏层**：`mask_formats.mbt`、`mask_policy.mbt` 与 `mask.mbt` 提供的
格式判定（11 个判定器，含身份证校验位、银行卡 Luhn 与 GB/T 2260 区划编码）、9 种中文业务场景脱敏器、策略引擎与不含原值的审计报告，在 `moon-csv-lite` 的 42 个
源码文件中没有任何对应实现。

CSV 编解码为独立实现（MIT，本仓库独立编写）的原因是可复现构建与评审可直接零依赖验证，
并非主张创新。若应要求改为依赖上游库，脱敏层可独立保留。详见
[`复审说明_第二轮_复用说明与脱敏扩展.md`](./复审说明_第二轮_复用说明与脱敏扩展.md)。

## 目录结构

```
moonbit-hackathon/
├── moon.mod              # MoonBit 项目清单
├── hello.mbt             # 示例函数（fib / is_prime / reverse / greet）
├── csv.mbt               # CSV 解析与序列化
├── text.mbt              # 文本规范化与切分
├── schema.mbt            # 行数据校验
├── mask.mbt              # 9 种敏感数据脱敏器
├── mask_formats.mbt      # 敏感数据格式判定
├── mask_policy.mbt       # 脱敏策略引擎与审计报告
├── mask_token.mbt        # 可逆令牌化（同值同令牌）
├── stats.mbt             # 数值统计
├── demo.mbt              # 端到端演示报告（被测试锁定）
├── examples/masking/     # 可运行示例：moon run examples/masking
├── *_test.mbt            # 测试
└── .github/workflows/    # CI（push 触发测试 + 构建）
```

## 许可证

MIT
