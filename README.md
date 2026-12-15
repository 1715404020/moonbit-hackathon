# MBT DataKit — MoonBit 数据处理工具包

[![CI](https://github.com/1715404020/moonbit-hackathon/actions/workflows/ci.yml/badge.svg)](https://github.com/1715404020/moonbit-hackathon/actions/workflows/ci.yml)

MBT DataKit 是一个纯 MoonBit 实现的数据处理基础库，解决数据管道中
「读取 → 清洗 → 校验 → 输出」链路上重复造轮子的问题。所有函数不依赖外部运行时，
可编译为 wasm / wasm-gc，适合浏览器、CLI 与边缘环境复用。

> 本仓库参加 2026 MoonBit 国产基础软件开源大赛·12 月黑客松（新项目申报）。
> 项目申报书见 [`项目申报书.md`](./项目申报书.md)（提交表单用，一页内）；含初审回应第 8 节的详细版见 [`申报书.md`](./申报书.md)；初审意见回应见 [`复审说明_可直接复制.md`](./复审说明_可直接复制.md)。

## 模块一览

| 模块 | 文件 | 功能 |
|---|---|---|
| CSV | `csv.mbt` | 按 RFC 4180 解析（引号转义、字段内换行）、序列化回 CSV |
| 文本 | `text.mbt` | 去空白、按单/多字符分隔、多空白折叠、行切分 |
| 校验 | `schema.mbt` | 行宽（列数不齐）+ 按列约束（必填 / 整数 / 任意），返回带行号的错误清单 |
| 脱敏 | `mask.mbt` | 手机号 / 身份证号 / 邮箱 / 姓名掩码，支持按列批量处理 |
| 统计 | `stats.mbt` | 均值、中位数、分位数（线性插值）、极值、总和、总体标准差 |

## 使用示例

```moonbit
let table = parse_csv("name,phone\n郭隆隆,13812345678\n")
let masked = mask_column(table, "phone", mask_phone)   // 138****5678
let schema = Schema::new([Column::new("name", col_required())])
let problems = schema.validate(masked)                  // 带行号的错误列表
```

`RowError::row()` 返回**源文件物理行号，表头计为第 1 行**；表头级问题（如缺列）返回 `0`。行宽不齐的行会额外产生一条 `column == ""` 的错误，消息形如 `row has 3 cells but header declares 2`。

## 已知限制

- `mask_phone` / `mask_id_card` 只按字符数决定掩码，**不校验输入格式**。对脏数据调用会得到「看起来已脱敏」的结果，建议先经 `Schema.validate` 或自行预检。
- `mask_column` 在列名不存在时**静默返回原表**，调用方需自行确认列存在。

详见 [`复审说明_第二轮_列数校验与差异说明.md`](./复审说明_第二轮_列数校验与差异说明.md) 第四节。

## 本地开发

```bash
moon test    # 28 个测试全部通过
moon build   # 构建
```

CI 在每次 push / PR 时执行 `moon test` 与 `moon build`（见 `.github/workflows/ci.yml`）。

## 与 NyaCSV 的关系

CSV 编解码与 `moonbit-community/NyaCSV`、`clhhhhh/moon-csv-lite` 等库存在功能重合，本项目不声称替代它们（CSV 编解码约占代码量 1/5）。定位差异：本项目是「解析 → 校验 → 脱敏 → 统计」的数据清洗管道，CSV 只是输入格式；差异点在行宽不齐检测、带行号的 Schema 校验、中文场景的脱敏规则与数值统计的组合式管道。解析器已按 RFC 4180 完整实现（引号字段内换行/CRLF、双引号转义）。详见 [`申报书.md`](./申报书.md) 第 8 节。

## 目录结构

```
moonbit-hackathon/
├── moon.mod              # MoonBit 1.0 项目清单
├── hello.mbt             # 示例函数（fib / is_prime / reverse / greet）
├── csv.mbt               # CSV 解析与序列化
├── text.mbt              # 文本规范化与切分
├── schema.mbt            # 行数据校验
├── mask.mbt              # 敏感数据脱敏
├── stats.mbt             # 数值统计
├── *_test.mbt            # 测试
└── .github/workflows/    # CI（push 触发测试 + 构建）
```

## 许可证

MIT