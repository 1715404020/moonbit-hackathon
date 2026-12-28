# MBT DataKit — 表格微数据发布与组合识别风险分析

[![CI](https://github.com/1715404020/moonbit-hackathon/actions/workflows/ci.yml/badge.svg)](https://github.com/1715404020/moonbit-hackathon/actions/workflows/ci.yml)
[![Pages](https://github.com/1715404020/moonbit-hackathon/actions/workflows/pages.yml/badge.svg)](https://github.com/1715404020/moonbit-hackathon/actions/workflows/pages.yml)

**▶ 在线 Demo：<https://1715404020.github.io/moonbit-hackathon/>** —— 浏览器内直接跑本仓库编译出的 wasm-gc 模块（0 宿主 import，数据不出浏览器）。

MBT DataKit 是一个纯 MoonBit 实现的表格隐私发布分析库，核心提供联合准标识符 k 匿名发布检查、双发布交集风险分析，以及 distinct / entropy l 多样性发布；同时保留 CSV、校验、脱敏和统计等表格基础模块。
项目可编译为 wasm / wasm-gc / JS，适合浏览器、CLI 与边缘环境复用。

**2026-12-18 重审调整：此前把脱敏层当主要增量的论证不成立。**
组委会指出 CSV 能力与 `moon-csv-lite`、脱敏校验/审计/可逆映射与 `moonbit-deid` 重合，本项目接受这一功能重合判断。
这些模块保留为基础，不再用它们宣称独有性，也不以源码行数、代码比例或提交数证明项目增量。

新增主线是**联合准标识符的群体级风险检查**：`privacy_release.mbt` 按多个字段的组合精确统计等价类，
小于 k 的类整组抑制，超出抑制预算则不生成 CSV；`privacy_composition.mbt` 对齐同一人群的两份发布分组，
检查两份单独合格的分组在取交集后是否缩小为单人。
这属于经典 k 匿名与组合风险方法的工程实现，不主张算法发明、生态首次或自动满足法律上的匿名化要求。

**2026-12-19 新增**：`privacy_diversity.mbt` 在 k 匿名分组之上增加**distinct l 多样性**检查——
每个发布的等价类除记录数 ≥ k 外，还须含 ≥ l 个互不相同的敏感列取值，否则整类抑制。
它针对 k 匿名单独无法防御的同质化攻击（一类记录敏感值全同时，知道目标的准标识符即可推断其敏感值）。
同样是经典方法的工程实现，不主张算法发明，也不等于 entropy/递归 l 多样性或 t 接近性。

**2026-12-19 再增**：`privacy_entropy_diversity.mbt` 进一步升级为**entropy l 多样性**——
每个发布等价类的敏感列取值分布须含 ≥ log₂(l) 比特香农熵，否则整类抑制。
distinct l 多样性只数不同值个数，防不住「类内 99:1、少数派几乎必中」的 dominance 攻击；entropy l 多样性可以。
MoonBit 的 `Double` 不提供对数、本库又坚持零依赖，故熵检查化为精确整数判据 `nⁿ ≥ lⁿ · Πnᵢⁿⁱ`
（等价于 H ≥ log₂l，n 为类大小、nᵢ 为各敏感值频数），全程用 `BigInt` 幂方算法精确计算，无浮点、无近似。
同为经典方法的工程实现（Machanavajjhala et al. 2007），不主张算法发明，也不蕴含 t 接近性或任何法律标准。

> 本仓库参加 2026 MoonBit 国产基础软件开源大赛·12 月黑客松。
> 当前 API 边界、实现来源和本地验收状态见 [`接口说明`](./docs/privacy-analysis.md)、[`来源记录`](./docs/provenance.md) 与 [`验收记录`](./docs/pre-submit-status.md)。十二月报名表要求申报书由选手本人撰写，一页以内 Markdown、至少三个完整预期场景；仓库中的技术资料不能代替本人申报书。
> 已提交的本人申报书 [`moonbit-hackathon-项目申报书.md`](./moonbit-hackathon-项目申报书.md) 是 2026-12-18 的报名时点快照，记录当时的 k 匿名/双发布主线与 70 项测试；后续增加 distinct / entropy l 多样性后，公开提交 `01b0604` / run #64 曾通过 99 项测试。本轮 CSV 与隐私边界修复提交 `eb46d13` / run #65 已在 wasm、wasm-gc、JS 全部成功，工作区新增的 6 项测试已纳入。保留原申报稿，不将其改写成新的本人材料。
> `项目申报书.md` 与 `复审说明_第三轮_群体隐私分析.md` 是 2026-12-18 的 AI 辅助技术历史快照，早于 distinct / entropy l 多样性实现；`申报书.md`、第二轮复审说明、`项目申报书.pdf`、`_proposal.html` 也未反映当前完整范围。它们不应作为当前验收说明或本人申报书提交。

## 新主线：一个可复现的反例

四个人的年龄分组分别为 `{u1,u2}`、`{u3,u4}`，地区分组分别为 `{u1,u3}`、`{u2,u4}`。
每份发布单看均为 2 人一组，但知道两组归属后，每个交集都只剩 1 人。单字段掩码和文本泄漏审计不计算此关系。

```bash
moon run examples/privacy_release
```

演示顺序：抑制预算 0 拒绝导出 → 预算 1 删除罕见类并仅导出声明列 → 两份各自 2 匿名的分组交集产生 4 个单人风险。
完整本地验收入口（Node.js 22+，已安装官方 MoonBit 工具链）：`node scripts/validate.mjs`。脚本从自身位置确定项目目录，在 wasm、wasm-gc 和 JS 三个目标上检查、测试、构建并核对演示输出；只跑单目标可加 `--target wasm`。不会安装软件、写账本、推送仓库或发布包。
失败结果不包含源表、单元格或部分 CSV，只提供固定状态码和总体计数；计数本身也可能敏感，不应直接公开审计结果。
既有解析器是宽容解析器：新 API 接受**已解析表格**，不把 CSV 语法完整性当作已证明属性。
`k` 只对声明字段及记录数成立；记录不一定代表独立个人。组合分析另行要求一人一行和完全一致的人群，拒绝重复主体或人群不一致。
本轮新增 distinct l 多样性与 entropy l 多样性（见 `privacy_diversity.mbt`、`privacy_entropy_diversity.mbt`）；自动泛化、差分隐私、真实攻击者识别率、递归 l 多样性及超过两份发布的组合检查仍不包含。

## 模块一览

| 模块 | 文件 | 功能 |
|---|---|---|
| 联合字段发布 | `privacy_release.mbt` | 声明 QI 与输出列，等价类计数、小类整组抑制、预算拒绝、仅成功返回 CSV |
| 双发布组合分析 | `privacy_composition.mbt` | 本地稳定主体对齐，两份分组交集风险，仅输出总计数 |
| l 多样性发布 | `privacy_diversity.mbt` | k 匿名分组 + 敏感列不同值数 ≥ l 检查，防同质化攻击，整类抑制与预算拒绝 |
| entropy l 多样性发布 | `privacy_entropy_diversity.mbt` | k 匿名分组 + 敏感列香农熵 ≥ log₂l 检查（精确整数判据 nⁿ ≥ lⁿ·Πnᵢⁿⁱ，BigInt 计算），防 dominance 攻击，整类抑制与预算拒绝 |
| CSV | `csv.mbt` | 宽容 CSV 编解码（保留空字段、引号转义、字段内换行），不作严格语法认证 |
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

`RowError::row()` 返回**CSV 记录序号，表头记录计为 1**；表头级问题（如缺列）返回 `0`。带引号字段可以跨多行，因此这个序号不保证等于源文件物理行号。行宽不齐的行会额外产生一条 `column == ""` 的错误，消息形如 `row has 3 cells but header declares 2`。

### 可审计的脱敏（推荐）

```moonbit
let policy = MaskPolicy::new([
  MaskRule::new("phone", "mobile", is_cn_mobile, mask_phone),
  MaskRule::new("card",  "bank",   is_bank_card, mask_bank_card),
]).with_strict()

let outcome = policy.apply(table)
  let masked_table = outcome.table()          // 输出表；strict 模式的无效值保持原值
let clean = outcome.is_clean()              // false：存在格式不符、缺失列或重复目标表头
let report = outcome.report_markdown()      // 审计表：masked / blank / invalid / missing / duplicate columns
```

`strict` 模式下，**校验器判定不符的单元格保持原值不动**并计入 `invalid`；某条策略的目标列重名时，该规则不处理这些列并在审计结果中标为 duplicate columns，其他唯一目标列仍可按规则处理。因此此结果不能未经检查就当作已脱敏数据交付；调用方应检查 `clean` 并拒绝不合格结果。
默认的 lenient 模式仍会掩码，但同样记录不符数量。两种模式下审计报告都只含计数，不出现任何原值。

### 可逆脱敏（需要分组或对账时）

```moonbit
let tokens = TokenMap::from_column("PHONE", table, "phone")
match tokens.apply(table, "phone") {
  Some(tokenized) => {
    // 13812345678 -> PHONE-1；同一个号码仍可 GROUP BY
    let restored = tokens.restore(tokenized, "phone")
  }
  None => ()  // 令牌冲突或目标表头重复时，拒绝继续
}
let report = tokens.report_markdown()          // 只有前缀与去重数量，无原值
// 需要跨批次对账时，可以把映射落成 JSON 文件随行带走（含原值，按敏感数据保管）
let json = tokens.to_json()
let tokens2 = TokenMap::from_json(json)        // 从文件恢复映射
```

空白值和不冲突的未知值保持原样；缺少目标列时返回未变的表格。若未知值刚好等于已分配令牌，或目标表头重名，`apply` 返回 `None`，防止后续恢复时把未知原值改成映射中的另一项。

### k 匿名 + l 多样性发布（防同质化攻击）

```moonbit
let table = parse_csv("age,disease\n20,flu\n20,flu\n20,flu\n20,flu\n30,cold\n30,flu")
let plan = LDiversityPlan::new(
  ["age"],            // 联合准标识符
  ["age", "disease"], // 输出列
  "disease",          // 敏感列（不必出现在输出里）
  2,                  // k：每类至少 2 条记录
  2,                  // l：每类至少 2 个不同的敏感取值
  4,                  // 抑制预算
)
let outcome = plan.release(table)
// age=20 一类有 4 条记录但敏感值全是 flu（distinct=1 < l=2）→ 整类抑制；
// age=30 一类 {cold,flu} distinct=2 → 通过。预算 4 足够，发布成功。
outcome.is_released()            // true
outcome.non_diverse_groups()     // 1：因多样性不足被抑制的类数
outcome.min_released_diversity() // 2：已发布类中最小的敏感取值数
```

`sensitive_column` 只用于类内多样性检查，**不必**出现在 `output_columns` 里；调用方自行决定输出哪些列。
空白敏感值、缺失列、ragged 行与空数据集都会 fail-closed 阻止整次导出；`report()` 只含状态码与计数，不含任何原值或列名。

### entropy l 多样性发布（防 dominance 攻击）

API 结构与 `LDiversityPlan` 完全一致，换成 `EntropyLDiversityPlan` 即可；判据从「不同值数 ≥ l」升级为「香农熵 ≥ log₂l」。
下面这个 3:1 的类，distinct 会放行、entropy 会抑制，直观体现后者更强：

```moonbit
// 一类 4 条记录，敏感值 {x, x, x, y}：distinct=2，distinct l 多样性(l=2)放行；
// 但熵仅约 0.81 比特 < log₂2=1，entropy l 多样性整类抑制。
let table = parse_csv("q,s\na,x\na,x\na,x\na,y")
let distinct_passes = LDiversityPlan::new(["q"], ["q", "s"], "s", 2, 2, 4).release(table).is_released()
// true
let entropy = EntropyLDiversityPlan::new(["q"], ["q", "s"], "s", 2, 2, 4).release(table)
entropy.is_released()         // false
entropy.reason()              // "no_rows_remaining"
entropy.non_diverse_groups()  // 1
```

熵判据用精确整数式 `nⁿ ≥ lⁿ · Πnᵢⁿⁱ`（BigInt 幂方）计算，全程无浮点近似。
完全均衡的类（如 {x,x,y,y}，熵=1=log₂2）在 l=2 时通过；齐类（熵=0）在 l≥2 时必被抑制；l=1 时 log₂1=0，任何类都通过（即无保护）。

可运行演示（合成数据，输出被 CI 逐行核对）：`moon run examples/entropy_diversity`，现场对比 distinct 放行、entropy 抑制同一个 3:1  dominance 类。

## 浏览器内 wasm Demo（`web/` + `webdemo/`）

上面的三个隐私分析示例也可以**在浏览器里直接改数据、改 k / l，当场看结果**：
<https://1715404020.github.io/moonbit-hackathon/>（已上线；仓库 About 的 Homepage 也指向此地址）。

- 页面只有一个静态壳（`web/index.html` + `web/style.css` + `web/app.js`），**不含任何隐私逻辑**；
  每一次分组、抑制、交集计数、熵判据都由 `web/webdemo.wasm` 里的 MoonBit 代码实时算出。
- `webdemo/main.mbt` 是一个 `foreign_library` 包，用 `#export_name` 把库里的
  `KReleasePlan`、`LDiversityPlan`、`EntropyLDiversityPlan` 和 `audit_composition` 包成 10 个 wasm 导出函数
  （`web_reset` / `web_push` / `web_run_kanon` / `web_run_composition` / `web_run_diversity` 等），
  请求与响应都是一小段 JSON，调用的是与 `examples/` 完全相同的公开函数。
- 产物 53,983 字节（52.7 KB）、**0 个宿主 import**、10 个导出，`WebAssembly.instantiate(bytes, {})` 直接实例化；
  不需要 JS 胶水代码，也不需要网络。数据始终留在浏览器标签页里。
- 三个标签页分别对应：k 匿名发布（请求预算 vs 预算 0 对照）、两份发布的组合交集审计（逐主体表）、
  distinct / entropy / entropy 严格对照三种 l 多样性；每个标签页都带预置数据和可直接编辑的表单。
  **全部输入都是示例/合成数据**，不要填入真实个人数据。
- 重新生成产物：`node scripts/build-web.mjs`（＝`moon build --target wasm-gc --release` 后把 wasm 拷到 `web/`，
  并校验 0 import、10 导出）；`web/webdemo.wasm` 不入库，由 Pages workflow 每次从源码重建。
  本地预览：`node scripts/serve-web.mjs` 后打开 <http://127.0.0.1:8765/>。
- 冒烟测试：`node scripts/web-smoke.mjs` 直接实例化 wasm、用 Node 里的 `WebAssembly` 跑三组请求
  并断言报告字符串、CSV 行尾、组合计数与 CLI 逐字一致（16 项断言）。

**部署**：`.github/workflows/pages.yml` 在 push 到 `main` 时构建 wasm-gc、跑一遍冒烟测试、把 `web/` 上传为 Pages 产物并部署。
仓库已开启 GitHub Pages（**Settings → Pages → Build and deployment → Source = GitHub Actions**），
提交 `b2605a1` 对应的 [Pages run #2](https://github.com/1715404020/moonbit-hackathon/actions/runs/52139624149) 构建与部署均成功，
线上页面已用真实浏览器验证三个标签页的结果。若在 fork 或新克隆上复用，需要先在该仓库把 Pages Source 改为 GitHub Actions 一次。

## 已知限制

- `mask_column` 在列名不存在时**静默返回原表**。需要感知这一点时请改用 `MaskPolicy::apply`，它会把该列记为 `missing`。
- `is_cn_id_card` / `is_bank_card` 只校验形态。需要拒绝录入笔误时改用 `is_cn_id_card_checksum`（GB 11643-1999 校验位）或 `is_bank_card_luhn`（Luhn 校验）。
- `mask_*` 系列是**不可逆**掩码；需要保留可还原能力时改用 `TokenMap`（可逆令牌化）。两者都不做加密替换。

## 可运行示例

```bash
moon run examples/masking
```

会依次打印：原始数据 → 结构校验（带 CSV 记录序号）→ 严格脱敏与审计表 → 令牌化 → 还原。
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

## 安装

模块已发布到 [mooncakes.io](https://mooncakes.io/docs/1715404020/moonbit-hackathon)（`1715404020/moonbit-hackathon@0.2.0`，MIT，零依赖）：

```bash
moon add 1715404020/moonbit-hackathon
```

或直接把本仓库作为本地模块引用。

## 本地开发

```bash
moon test    # 新旧功能回归测试；以本次终端结果为准
moon build   # 构建
moon check --deny-warn
moon test --target wasm-gc --deny-warn
moon run examples/privacy_release
```

新增 API 的输入约束、结果语义和信任边界见 [接口说明](./docs/privacy-analysis.md)，AI 辅助、算法参考、合成测试数据和生态调研范围见 [来源记录](./docs/provenance.md)。

CI 已配置为在 wasm、wasm-gc 和 JS 分别执行无警告检查、测试、构建及三个示例（masking、privacy_release、entropy_diversity，见 `.github/workflows/ci.yml`）。全仓旧源码现已按同一官方格式器整理，验收入口执行真正的 `moon fmt --check`，不再只检查新增文件。演示输出与预期逐行核对，不能仅凭进程退出成功就忽略演示中的失败提示。未推送前不将本地成功描述为远端 CI 通过。
工具链已固定：发行版和核心库均为 `1.0.0-rc3+59b6157b9`（moonc v1.0.0-rc3+59b6157b9，满足验收通知「moonc 不低于 1.0.0-rc3」），安装 Action 固定至 v1.27 对应提交，详见 `toolchain.lock.json`。所有验收模式会核对实际 moon/moonc/moonrun 版本，不一致即退出；升级须明确修改锁文件、CI 配置并重新验收。2026-12-27 按验收通知从 `1.0.0-rc2+ca74ebe6d` 升级至 `1.0.0-rc3+59b6157b9`：moon 0.1.20261218、moonrun 0.1.20261218；升级后全仓格式检查通过，110 项测试在 wasm/wasm-gc/js 三目标全部通过。
浏览器 wasm Demo 提交 `65c0beb` 的 [CI run #77](https://github.com/1715404020/moonbit-hackathon/actions/runs/52140390464) 在 wasm、wasm-gc、JS 三个目标全部 success，[Pages run #3](https://github.com/1715404020/moonbit-hackathon/actions/runs/52140390522) 的构建与部署也成功；2026-12-28 在该快照复跑本地完整验收，三目标各 110/110、全仓格式检查通过。此后仅文档对齐提交 `fec764e`，其 [CI run #78](https://github.com/1715404020/moonbit-hackathon/actions/runs/52227600121) 三目标 success、[Pages run #4](https://github.com/1715404020/moonbit-hackathon/actions/runs/52227600079) 构建与部署 success。此前功能代码快照 `eb46d13` / [run #65](https://github.com/1715404020/moonbit-hackathon/actions/runs/50792678090) 亦三目标 success，该快照本地完整验收为 105/105（2026-12-25 月度维护新增 5 项契约测试后套件为 110/110，见 `docs/pre-submit-status.md`）。公开测试快照中的参考计算覆盖 4,374 种单次发布输入与策略组合，原组合分析覆盖 256 对分组，distinct l 多样性与 entropy l 多样性的 oracle 各覆盖 256 张小型表；entropy 另覆盖 l=3 的精确边界、l=3 下两种取值的失败边界、2:1:1 偏斜分布、Unicode 空白敏感值和 32 行均衡类。以上是有限穷举与针对性边界测试，不代表对任意数据的形式化证明。提交准备状态见 [验收记录](./docs/pre-submit-status.md)。
全仓格式门禁现已纳入验收；历史模块仅采用官方格式/语法规范化，不把格式变化计为新增功能。JS 后端也纳入 CI 矩阵。

## 与 moon-csv-lite、NyaCSV 的关系

**本项目不声称在 CSV 编解码、清洗、Schema 校验、统计四组能力上的原创性。**
这些能力已被 [`moon-csv-lite`](https://github.com/clhhhhhh/moon-csv-lite)（MIT）与
`moonbit-community/NyaCSV` 更完整地覆盖——`moon-csv-lite` 另有质量门、漂移检测、图表预览、
HTML 导出与 CLI，本项目均无。

此外，[`moonbit-deid`](https://github.com/ljlljl678/moonbit-deid) 已覆盖格式校验、文本脱敏、审计、稳定映射及若干发布质量检查。
所以“CSV 库没有脱敏功能”不能再用于证明本项目增量。
本轮比较限定为两个对照仓库的 README 和已核读源码：未检出相同的联合 QI 等价类抑制预算发布与双发布交集检查链路，
不据此推断其他版本或整个生态均无类似实现。比较来源的具体范围见 [`来源记录`](./docs/provenance.md)。

CSV 编解码作为历史基础模块保留，既不计入本轮新增能力，也不主张相关功能创新。与 `moon-csv-lite`、`moonbit-deid` 的有限范围对照见
[`来源记录`](./docs/provenance.md)；当前实现和信任边界见 [`接口说明`](./docs/privacy-analysis.md)。

## 目录结构

```
moonbit-hackathon/
├── moon.mod              # MoonBit 项目清单
├── privacy_release.mbt   # 联合 QI 分组、抑制与发布预算
├── privacy_composition.mbt # 两次发布分组交集分析
├── privacy_diversity.mbt   # l 多样性发布：k 匿名 + 敏感列不同值数 ≥ l
├── privacy_entropy_diversity.mbt # entropy l 多样性发布：k 匿名 + 敏感列熵 ≥ log₂l（BigInt 整数判据）
├── privacy_release_test.mbt # 新增隐私功能测试
├── privacy_diversity_test.mbt # l 多样性测试（含 256 表暴力 oracle）
├── privacy_entropy_diversity_test.mbt # entropy l 多样性测试（含 256 表暴力 oracle 与 distinct 对比）
├── privacy_release_properties_test.mbt # 独立逐人计数参考与快照边界测试
├── scripts/validate.mjs   # Windows/Linux 本地与 CI 共用验收入口
├── scripts/build-web.mjs  # 构建 webdemo/ 的 wasm-gc 产物并铺到 web/（0 import、10 导出校验）
├── scripts/web-smoke.mjs  # Node 直接实例化 wasm 的 16 项冒烟断言（与 CLI 输出逐字比对）
├── scripts/serve-web.mjs  # 零依赖本地静态服务器（127.0.0.1:8765，仅供本地预览）
├── web/                  # 浏览器 Demo 静态页（index.html / style.css / app.js，无隐私逻辑）
├── webdemo/              # foreign_library wasm 导出层（10 个导出函数，无隐私逻辑）
├── docs/                 # 接口边界与来源说明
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
├── examples/privacy_release/ # 群体隐私演示：moon run examples/privacy_release
├── examples/entropy_diversity/ # l 多样性演示：moon run examples/entropy_diversity
├── *_test.mbt            # 测试
└── .github/workflows/    # CI（push 触发三目标测试 + 构建）与 Pages（构建 wasm + 部署 web/）
```

## 许可证

MIT
