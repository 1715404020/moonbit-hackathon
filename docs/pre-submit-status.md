# 验收准备与当前状态

2026-12-18，Windows 本地验收；同日已推送至 GitHub，远端 CI 已通过。本文是 AI 辅助技术记录，不是选手本人撰写的报名申报书。

**2026-12-19 更新：** 选手已于 12-18 提交报名表与本人撰写的申报书。仓库此后新增 distinct l 多样性（`14be963`）与 entropy l 多样性（`1a26ebd`）、可运行 entropy 示例（`7fef2e7`），测试数由 70 增至 96；对应远端 CI run #49、#51、#52、#53 均 success。下表数字已按当前仓库状态更新。

**2026-12-21 更新：** 组委会通知项目已通过报名初审；通知同时说明最终验收仍会评估项目完成度、代码质量、开源合规性与 MoonBit 生态相关性。按[十二月赛官方规则](https://moonbitlang.github.io/Hackathon2026/events/2026-12/)，初审通过对应价值 300 元的 MoonBit365 Token 启动支持；**500 元是现金完成支持，须开发完成并通过本期项目验收后发放**，不是初审通过即发。参赛者已确认完成 MoonBit365 账号相关操作；官网要求用飞书报名表中填写的 GitHub 账号注册、登录 MoonBit365（[奖励领取说明](https://moonbitlang.github.io/Hackathon2026/#moonbit365-token-claim)），仍需本人核实账号匹配。赛事交流群昵称也须与该 GitHub ID 一致，以免影响奖金发放。官网 [Token 条款](https://moonbitlang.github.io/Hackathon2026/#moonbit365-usage) 规定赛事额度仅用于本人本次参赛项目，不得转让或共享；任务操作记录会保留，粘贴代码片段或提交文件也可能随任务保留。练习和额度使用只用公开代码与合成数据。该次文档更新前的本地 `node scripts/validate.mjs` 已在 wasm、wasm-gc、JS 三个目标通过；该条更新只改文档。

**2026-12-21 更新：** 参赛者转述赛事群通知，统一验收预计在下月初（2027 年 1 月初）进行；具体日期、时间和验收提交方式仍以组委会通知为准。提交 `064c397` 的 [GitHub Actions run #58](https://github.com/1715404020/moonbit-hackathon/actions/runs/50768521465) 三目标全部成功。根据只读复核补入 3 项 entropy 边界测试；提交 `5a1cfc1` 的 [run #59](https://github.com/1715404020/moonbit-hackathon/actions/runs/50770350119) 三目标全部成功。随后 `7b3afcd` 的 [run #60](https://github.com/1715404020/moonbit-hackathon/actions/runs/50771041096)、`3ba5b55` 的 [run #61](https://github.com/1715404020/moonbit-hackathon/actions/runs/50772247087) 均三目标成功。Unicode 空白 fail-closed 修复 `346699b` 的 [run #62](https://github.com/1715404020/moonbit-hackathon/actions/runs/50775668336) 三目标成功；随后来源文档提交 `01b0604` 的 [run #64](https://github.com/1715404020/moonbit-hackathon/actions/runs/50777314675) 也三目标成功。run #64 的成功页面另有 3 条弃用提示：`actions/checkout@v4` 和 `actions/setup-node@v4` 的 Node.js 20 运行时被强制切至 Node.js 24；未影响该次成功结果。该已验证快照为 99/99。

**2026-12-21 完整边界修复与远端验证：** 修复合法的单列 CSV 空字段在 EOF 被丢弃的问题，并丢弃末尾未闭合引号的记录；拒绝空白/重复映射、未知原值与令牌撞值，以及重复目标表头；保留 JSON 控制字符的完整往返。新增 6 项测试后，`node scripts/validate.mjs` 通过格式检查，并在 wasm、wasm-gc、JS 各自通过 105/105。提交 `eb46d13` 已推送；[GitHub Actions run #65](https://github.com/1715404020/moonbit-hackathon/actions/runs/50792678090) 覆盖该完整 SHA，三个目标 job 全部 success。99/99 是先前 run #62/#64 的历史快照。

**2026-12-21 CI 修正记录：** commit `54c4fb6` 的 run #56 在全仓格式步骤失败，原因是 `moon.mod` 中新增的关键词数组没有按官方格式拆行，三个目标在测试前都停止。已改正该元数据格式；随后本地完整验收通过格式、检查、构建和演示，新增边界测试前的 96 项均通过。修正提交 `164ed0f` 的 [run #57](https://github.com/1715404020/moonbit-hackathon/actions/runs/50768147794) 三个目标均成功。

**2026-12-25 月度维护：** 新增 `privacy_composition_test.mbt`（4 项契约测试：`status()` 字符串、重复/空白主体 ID 拒绝、individually_below_k 独立计数、两种结果下 report 的隐私边界），并在 `mask_test.mbt` 钉桩 legacy `mask_column` 列缺失时静默返回原表的已记载限制（1 项测试）；套件由 105 增至 110，本地完整验收三个目标各 110/110。

**2026-12-27 验收通知应对（关键）：** 赛事群发布 12 月月度验收通知，验收内容取决于 **2026-12-31 23:59 的仓库快照**，2027 年 1 月第一周验收。逐条对照 9 项要求，发现两项硬缺口并已补齐：
1. **moonc 版本**：通知要求不低于 `1.0.0-rc3`；原锁定 `1.0.0-rc2+ca74ebe6d` 不满足。已升级并锁定 **`1.0.0-rc3+59b6157b9`**（moon 0.1.20261218 (6ec65ea)、moonc v1.0.0-rc3+59b6157b9、moonrun 0.1.20261218 (6ec65ea)）；`toolchain.lock.json`、`.github/workflows/ci.yml` 同步改；升后 `moon fmt --check` 通过，三目标本地完整验收 110/110 通过。
2. **发布到 mooncakes.io**：通知第 8 条。此前未发布（旧记录写「官方验收未硬性要求」），现有要求须发。发布包名 `1715404020/moonbit-hackathon`，版本 0.2.0，MIT 许可，moon.mod 的 `repository`/`license`/`readme` 均已具备。**2026-12-27 已发布成功**：用户用本人 GitHub 账号（1715404020）完成 `moon login` 的 GitHub OAuth 授权，`moon publish` 返回 `Server status: 200 OK`；`moon view 1715404020/moonbit-hackathon` 显示 `Published: 2026-12-27T09:46:37Z`、License: MIT、Downloads: 1、Latest: 0.2.0；registry API 返回 `visibility: PUBLIC`, `version: 0.2.0`, `deps: {}`, checksum `153f8250...`。

rc3 升级已推送 `0ece157`，远端 [CI run #72](https://github.com/1715404020/moonbit-hackathon/actions/runs/52082624729) 三目标 success；文档提交 `6895da6` 的 [run #73](https://github.com/1715404020/moonbit-hackathon/actions/runs/52087112826) 也三目标 success。

**9 项要求当前状态：全部满足。** ①MoonBit 主语言 ✓ ②公开仓库、提交清晰 ✓ ③源码结构清晰 ✓ ④README 完整可复现 ✓ ⑤CI 覆盖检查/构建/测试（wasm/wasm-gc/js 三矩阵，rc3 锁定）✓ ⑥可运行示例 3 个 ✓ ⑦110 项测试覆盖核心路径 ✓ ⑧mooncakes.io 已发布（0.2.0，PUBLIC）✓ ⑨MIT 许可证 ✓。验收依据为 **2026-12-31 23:59 的仓库快照**；在此之前的 push 都会进入快照。

其余 7 条核对：①主要语言为 MoonBit ✓；②GitHub 仓库公开、提交记录清晰 ✓；③源码结构清晰 ✓；④README 含目标/安装/用法/示例 ✓；⑤CI 覆盖检查、构建、测试（wasm/wasm-gc/js 三矩阵）✓；⑥可运行示例 3 个（examples/masking、privacy_release、entropy_diversity）✓；⑦测试 110 项覆盖核心路径（含穷举对照与边界）✓；⑨MIT（OSI 认可）✓。
参照物：官方直播提到用 MoonBit365 开发的参照验收项目 abc2midi（约 70 分水平）。验收前不再需要交表，保持开发并推 GitHub 即可；**12-31 23:59 快照前必须把 rc3 升级和 mooncakes 发布完成并推上去**。

**2026-12-28 新增浏览器内 wasm Demo（`web/` + `webdemo/`）：** 用户要求「补一个最小静态网页 Demo」。新增 `webdemo/`（`foreign_library` 包，用 `#export_name` 导出 10 个函数，无隐私逻辑）、`web/`（纯静态 HTML/CSS/JS，无隐私逻辑，全部在浏览器内计算）、`scripts/build-web.mjs`、`scripts/web-smoke.mjs`、`scripts/serve-web.mjs` 与 `.github/workflows/pages.yml`。`moon build --target wasm-gc --release` 产出 `webdemo.wasm`：**53,983 字节、0 个宿主导入、10 个导出**（`WebAssembly.instantiate(bytes, {})` 即可实例化，无 JS 胶水、无网络依赖）。`node scripts/web-smoke.mjs` 直接实例化 wasm 跑 k 匿名 / 组合交集 / 多样性三组请求，**16/16 断言通过**（报告字符串、CSV 行尾、组合计数与 CLI 输出逐字一致）；真实浏览器（1516px 与 390px 视口）打开页面验证 wasm 加载、预置切换、k=4 预算拒绝、三标签页结果与 `#gate` 状态。README 已加「浏览器内 wasm Demo」小节与新入口；`web/webdemo.wasm` 不入库，由 Pages workflow 每次从源码重建。

**2026-12-28 文档与仓库元数据对齐：** 复查发现三处过时表述并改正：README 的「若 Pages 尚未开启」改为已上线；README 与接口说明把「最新 CI」从 `eb46d13` / run #65 更新为当前 head `65c0beb` / [CI run #77](https://github.com/1715404020/moonbit-hackathon/actions/runs/52140390464)（三目标 success，[Pages run #3](https://github.com/1715404020/moonbit-hackathon/actions/runs/52140390522) 构建与部署 success），接口说明的 105 项改为 110 项并保留 105 的历史注明；同时给 GitHub 仓库 About 填上 Homepage <https://1715404020.github.io/moonbit-hackathon/>，topics 补 `k-anonymity`、`l-diversity`、`privacy`。改文档前已在 `65c0beb` 快照复跑 `node scripts/validate.mjs`：三目标各 110/110、全仓格式通过。文档对齐提交 `fec764e` 已推送，其 [CI run #78](https://github.com/1715404020/moonbit-hackathon/actions/runs/52227600121) 三目标 success、[Pages run #4](https://github.com/1715404020/moonbit-hackathon/actions/runs/52227600079) 构建与部署 success。

**提交与部署：** 提交 `b2605a1` 已推送，[CI run #76](https://github.com/1715404020/moonbit-hackathon/actions/runs/52139135505) 三目标 success；通过 GitHub API 开启 Pages 并把 Source 设为 GitHub Actions 后（`build_type=workflow`），手动触发 [Pages run #2](https://github.com/1715404020/moonbit-hackathon/actions/runs/52139624149)，`Build wasm demo` 与 `Deploy to GitHub Pages` 两个 job 全部 success。**线上地址 <https://1715404020.github.io/moonbit-hackathon/> 已用真实浏览器验证**：`#gate` 显示 53,983 字节 / 0 宿主导入 / 10 导出，三个标签页的 `released`、`intersection_below_k` 等结果与本地/CLI 一致。推送时 Pages 尚未开启导致 Pages run #1 的 deploy 失败，属一次性顺序问题（开启 Pages 前 push 触发），开启后重跑已成功。本地完整验收 `node scripts/validate.mjs` 依旧三目标 110/110 通过、全仓格式通过。

## 这轮真正修复的问题

原 CI 将具体文件路径传给 `moon fmt --check`，但该命令按文件选择所在包，因此仍扫描旧文件并失败。前一轮暂时绕过旧模块，只检查五个新增文件；本轮已按官方格式器整理全仓历史源码，统一入口直接运行全仓 `moon fmt --check`，不再绕过旧模块。

另一项审查问题是 `latest` 工具链漂移。本轮已修复：CI 发行版和核心库都固定为 `1.0.0-rc2+ca74ebe6d`，安装 Action 固定至 v1.27 的提交 `31d563abde3bedd3ea78c9c53d4c02fa76e71178`。锁文件记录预期 moon/moonc/moonrun 版本，所有验收模式先验证，错版本直接拒绝。
此前认为固定版本不能下载，是误把 moon 构建工具版本作为发行版；改用 moonc 编译器发行版后，Linux/Windows 二进制和核心库四个官方归档地址均返回 HTTP 200。

2026-12-18 推送提交 `5a3f8fd` 后，远端工作流 `50266590072` 实际完成且三个矩阵任务（wasm、wasm-gc、js）全部 success，即固定版本工具链在云端安装并跑通了检查、测试、构建和示例。本地与 Colab 结果之外，这一项现在有对应提交的远端证据。

演示原来只有正常退出检查；即使走入 `INVALID SYNTHETIC FIXTURE` 分支也可能退出成功。现按完整预期结果核对预算拒绝、允许导出和交集风险三个阶段，输出漂移会报错。

顺带修正了旧 API 文档把 `RowError::row()` 称为“源文件物理行号”的错误。表格解析器接受引号内换行，却不记录原始字节位置；这个值实际是 CSV 记录序号。接口注释、README 和测试已明确记录该行为。

## 官方公开验收项自查

| 官网标准 | 当前证据 | 待完成事项 |
| --- | --- | --- |
| MoonBit 为主要实现语言 | 核心 API、测试和示例为 MoonBit；run #77（`65c0beb`）在 wasm、wasm-gc、JS 上成功 | 无已知工程缺项 |
| 公开、连续、可追踪的开发记录 | GitHub `main` 已包含 `eb46d13` 与浏览器 Demo 提交 `b2605a1`、`65c0beb`；run #65/#76/#77 三目标成功，run #77 的 Pages run #3 部署成功 | 等待组委会最终验收通知与结论 |
| README、可运行示例和必要测试 | README 提供示例命令；`privacy_release`、`entropy_diversity` 和 `masking` 有 CI 演示；三目标本地验收各 110/110（2026-12-25 维护后套件，12-28 在 `65c0beb` 复跑）；浏览器 wasm Demo 冒烟 16/16 | 等待组委会最终验收 |
| 本期实质新增工作 | 联合 QI 分组/抑制、双发布交集分析、distinct 与 entropy l 多样性均有实现、测试和演示 | 维护性 CSV 修复不作为本期主要新增工作的依据 |
| 开源合规和来源说明 | 根目录 MIT LICENSE；来源档案列出 k 匿名与 l 多样性的参考文献、对照范围和限制 | 无已知缺项 |
| AI 使用可解释 | 来源档案说明 AI 参与范围和复核责任 | 参赛者本人仍须能解释技术选择并承担最终质量责任 |

## 可复现入口

本轮本地完整验证使用 Node.js 24.22.3；此前环境记录为 Node.js 26.13.0。MoonBit 工具链固定为 moon 0.1.20261218 (6ec65ea)、moonc v1.0.0-rc3+59b6157b9、moonrun 0.1.20261218 (6ec65ea)（2026-12-27 起，见 `toolchain.lock.json`）。CI 配置使用 Node.js 22；脚本仅使用该版本支持的标准库。

```text
node scripts/validate.mjs
node scripts/validate.mjs --format-only
node scripts/validate.mjs --toolchain-only
node scripts/validate.mjs --target wasm --demo-only
```

完整命令依次执行：固定工具链版本校验、全仓格式检查、三个后端的无警告检查/测试/构建、旧示例退出状态检查、新示例精确输出比较。
默认后端为 wasm、wasm-gc、JS；可用 `--target` 选择一个后端。脚本根据自身位置定位工程，不要求终端当前目录恰好是仓库。
命令不安装或升级工具链、不发布包、不推送 Git、不提交表单；运行会更新正常的 `_build` 构建产物。

## 实测结果

| 检查 | 结果与范围 |
| --- | --- |
| 全仓源码格式 | 通过官方 `moon fmt --check` |
| 工具链漂移 | CI 固定二进制/核心库/安装 Action 版本，本地入口校验版本 |
| wasm 检查、测试、构建 | run #77 job success；2026-12-28 本地完整脚本 110/110 |
| wasm-gc 检查、测试、构建 | run #77 job success；2026-12-28 本地完整脚本 110/110 |
| JS 检查、测试、构建 | run #77 job success；2026-12-28 本地完整脚本 110/110 |
| Linux x86-64 native（Colab CPU，GCC 13.3.0） | 同一锁定版 MoonBit；无警告检查、构建、70/70 测试、两个示例均通过（l 多样性新增后未重跑 native）；核对了隐私演示的三个关键状态 |
| 三后端旧示例 | 退出成功；原示例逻辑另有基线测试 |
| 三后端新示例 | 与预期输出一致，非仅验证退出成功（`privacy_release` 与 `entropy_diversity` 均逐行比对） |
| 远端 CI（`5a3f8fd`、`14be963`、`1a26ebd`、`7fef2e7`、`5bf11c0`、`5a1cfc1`、`7b3afcd`、`3ba5b55`、`346699b`、`01b0604`、`eb46d13`） | 工作流 run #49、#51、#52、#53、#59、#60、#61、#62、#64、#65 的 wasm、wasm-gc、JS 三个矩阵任务全部 success，对应固定版本工具链在云端实际运行；run #64 有 3 条 Node.js 20 弃用警告 |
| 单次发布参考计算 | 243 种五行分组 × 3 种 k × 6 种抑制预算，共 4,374 种策略案例 |
| 双发布参考计算 | 256 对四人二元分组，与直接逐人计数比较 |
| distinct / entropy l 多样性参考计算 | 各 256 张小型表，与独立暴力 oracle 比较 |
| 新边界 | 源表修改不改变已构建快照、非法列声明、冒号与补充平面 Unicode；entropy 覆盖齐类 H=0、均衡类 H=1、l=4 和 l=3 精确边界、l=3 下两种取值的失败边界、2:1:1 阈值下方、Unicode 空白敏感值、32 行均衡类 |

报名时的 70 项是当时的测试声明数；run #64 的公开快照含 99 项。提交 `eb46d13` 已把工作区新增的 6 项测试公开，该快照的完整本地验收三个目标各为 105/105，run #65 对应测试步骤全部通过；2026-12-25 月度维护后套件为 110/110。4,374 和 256 是测试内部案例数量，不能相加充当测试数量或人工验收次数。

## 统一验收前的准备事项

1. ~~本人撰写申报正文~~ 已完成：选手于 2026-12-18 提交报名表与本人撰写的申报书，并存档于仓库（`moonbit-hackathon-项目申报书.md`）。该快照如实保留报名时的 70 项测试与 k 匿名/双发布范围，不包含 12-19 后新增的两种 l 多样性；验收时由参赛者本人说明这是报名后完成的扩展。若需更新正式申报材料，应先按组委会允许的渠道和方式处理，不能由 AI 改写后冒充本人撰写。
2. **持续维护与冻结证据：** 实质功能提交包括 `14be963`（distinct l 多样性）、`1a26ebd`（entropy l 多样性）和 `7fef2e7`（可运行示例与 CI 精确核对）；`3f74d36` 澄清 README 范围，`54c4fb6` 对齐验收文档与包元数据。随后新增 entropy 边界测试；本轮加入 `l` 大于敏感值种类数时的精确失败早退、Unicode White_Space 敏感值拒绝、CSV EOF 边界、空白/重复映射拒绝、令牌冲突处理、JSON 控制字符往返及重复表头 fail-closed 检查。提交 `eb46d13` 已推送，run #65 三目标全部 success；下一步等待组委会最终验收通知和结论。
3. **核对奖励账号与额度使用：** 由参赛者本人确认赛事群昵称与报名 GitHub ID 完全一致，并用飞书报名时填写的同一 GitHub 账号注册、登录 MoonBit365；官方说明账号不一致可能影响奖励发放。赛事 Token 仅用于本次参赛项目，不转让、不共享；这些账号与实际使用情况不能由仓库核验。
4. **不要把包发布当成当前硬门槛：** 官网公开验收项列出主要语言、公开可追踪开发、README/示例/测试、本期实质新增、开源合规和 AI 可解释，没有列 Mooncakes 发包。旧 dry-run 的登录提示不代表必须发布；若组委会后续明确要求，再按通知处理。
5. **最终项目验收待完成：** 报名初审已通过，最终验收尚未通过。组委会已转述统一验收预计在 2027 年 1 月初；准确日期、时间和提交方式以最新通知为准。500 元现金完成支持仍以开发完成并通过验收为条件。

## 已知限制

- 工具链升级须同步修改锁文件和 CI 并重跑验收；版本校验不证明本地核心库文件未被人为修改，也不代替远端实际运行。
- native 结果仅覆盖 Colab 的 Linux x86-64；未验证 Windows native。未在真实机构/个人数据上证明识别攻击效果。
- k 匿名和交集分析是已有方法；不主张发明算法、全生态唯一、法律合规认证或保证过审。

本文说明工程已经做到的部分与尚未完成的外部步骤，不是“已经提交成功”的凭据。

## 2026-12-31 23:59 快照

- 记录时间：2026-12-31 20:00（Asia/Shanghai，快照前体检 #2，早于 22:30 记录窗口；验收冻结仍为 2026-12-31 23:59）。
- HEAD：`63e5625b934ad0a5a648d14c0e452bd7f3290382`（短 sha `63e5625`，提交时间 2026-12-28 13:01:49 +0800，`origin/main` 一致，`git status --short` 为空）。
- CI：run #79（run id `52228422034`）success，head `63e5625`；wasm / wasm-gc / js 三个矩阵 job 全部 success。
- Pages：run #5（run id `52228421966`）success，head `63e5625`；Build wasm demo 与 Deploy to GitHub Pages 均 success。
- 本地全量验证：`node scripts/validate.mjs` 退出码 0；固定工具链校验通过，全仓格式通过，wasm / wasm-gc / js 各 110/110 passed、0 failed；三后端各示例输出核对通过。
- web-smoke：`node scripts/web-smoke.mjs web/webdemo.wasm` 16/16 PASS；wasm 53983 字节、0 imports。
- 线上：https://1715404020.github.io/moonbit-hackathon/ HTTP 200；`/webdemo.wasm` HTTP 200，53983 字节（`application/wasm`）。
- 包：`moon view 1715404020/moonbit-hackathon` 为 `0.2.0` PUBLIC，Latest `0.2.0`，版本列表仅 `0.2.0`，Published 2026-12-27T09:46:37Z。
- 本次记录仅追加本段快照信息，未改代码。