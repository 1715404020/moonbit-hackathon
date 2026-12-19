# AI4S recon 2
## guide 1-140
## 参赛指南

本指南按顺序说明参赛要做的事：注册队伍、准备账号、跑通基础 Agent、后训练、正式评测、上传材料。各赛道的任务、工具、规则和计分见 `topics/` 下的赛道文档，评测 SDK 的用法见 `sdk.md`。

### 比赛要做什么

每个赛道给出一类科研任务和一组官方工具。选手用 PyTRiO 对 Qwen3.5-4B 做后训练，让这个 4B 模型驱动的 Agent 在无人干预的情况下多轮调用工具，完成任务。

选手提交的不是答案文件，而是一次评测运行：用训练好的模型跑完全部测试题，由评测平台判分。各平台的分工如下：

| 环节 | 平台 | 做什么 |
| --- | --- | --- |
| 训练 | PyTRiO | 用 PyTRiO 的 Python SDK 训练 Qwen3.5-4B 的 LoRA 权重，方法不限（SFT、RL 等）。费用可以用代金券支付 |
| 记录 | SwanLab | 记录全部训练过程。上传评测材料时附上实验链接 |
| 推理 | PyTRiO | 通过 PyTRiO 的 OpenAI 兼容接口调用训练好的权重 |
| 评测 | 评测平台和 rsijudge SDK | 领题、执行官方工具、提交答案、记录轨迹；平台判分和排名 |
| 辅助（可选） | WorkBuddy | AI 助手，可以读赛道文档、帮忙写代码 |

### 第 1 步：注册队伍

1. 队长在评测平台 https://rsi-judge.115.zone 注册队伍。每队一个账号，1–5 人。
2. 填写队长和每位队员的姓名、单位、职位、邮箱和手机号，选择一个参赛赛道。报名截止前可以更换一次赛道。报名截止时间见平台主页。
3. 等待审批。审批结果一般在 24 小时内发到注册邮箱，请注意查看。没有收到时，请检查垃圾邮件。

审批通过前，队伍可以登录和修改资料，但不能生成队伍令牌，也不能使用评测 SDK。报名被驳回时，按邮件中的原因修改资料后重新提交。

### 第 2 步：等待审批时，注册平台账号、下载资料包

以下几件事不依赖审批结果，注册队伍后就可以做：

1. **PyTRiO**：在 https://pytrio.com 注册账号，在控制台「总览」页复制 API Key。然后安装 SDK 并登录：

   ```bash
   pip install "pytrio>=0.2.10"
   trio login                          # 粘贴 API Key
   export PYTRIO_API_KEY=<API Key>     # 基础 Agent 调用推理接口时使用
   ```

   PyTRiO 的使用文档：https://docs.pytrio.com

2. **SwanLab**：在 https://swanlab.cn 注册账号，在设置页 https://swanlab.cn/settings 复制 API Key：

   ```bash
   pip install swanlab
   swanlab login                       # 粘贴 API Key
   ```

3. **WorkBuddy**（可选）：在 https://www.workbuddy.cn 注册账号。赛道页的「使用 Workbuddy 分析这道题」按钮会让它读取赛道文档。

4. **资料包**：下载 https://rsi-judge.115.zone/api/web/c/ai4s-2026/files/ai4s-kit.zip （平台主页的「资料」，不需要登录），解压后在资料包根目录工作。资料包包括：
   - `guide.md`：本指南；
   - `sdk.md`：评测 SDK 使用说明；
   - `topics/`：5 个赛道的赛道文档；
   - `agents/`：每个赛道的基础 Agent（未训练的 Qwen3.5-4B 加提示词和工具调用循环），可以修改或重写；
   - `data/`：`rsijudge download` 把赛道数据下载到这里。

5. 阅读本队赛道的赛道文档，了解任务、工具、规则和计分。

### 第 3 步：审批通过后，兑换代金券、配置评测 SDK

审批通过的邮件里有两个兑换码，平台的「队伍」页也会显示：

| 兑换码 | 内容 | 兑换入口 | 有效期至 |
| --- | --- | --- | --- |
| PyTRiO | 100 元代金券 | https://pytrio.com/billing?tab=balance | 2027-01-31 |
| WorkBuddy | 标准版 1 个月 | https://www.workbuddy.cn/pricing/ | 2027-03-10 |

然后在平台的「队伍」页生成队伍令牌，安装评测 SDK 并下载赛道数据（建议 Python 3.10 及以上）：

```bash
pip install rsijudge                               # 光谱证认用 'rsijudge[spectra]'，核磁谱图用 'rsijudge[nmr]'
rsijudge login --url https://rsi-judge.115.zone    # 粘贴队伍令牌，只需一次
rsijudge download <赛道名>                          # 下载到 ./data/<赛道名>
rsijudge prepare <赛道名>                           # 只有 bridge 和 lean_prover 需要
```

- 赛道名：`paper_search`（论文搜索）、`spectra`（光谱证认）、`nmr`（核磁谱图结构解析）、`bridge`（桥梁结构设计）、`lean_prover`（形式化定理证明）；
- 数据包里除了赛道数据，还有本赛道的基础 Agent（`data/<赛道名>/agent/`，与资料包中的相同），以及赛道文档、SDK 说明和本指南（`data/<赛道名>/docs/`）；
- 令牌全队共用，不要提交到公开仓库；
- `lean_prover` 要先安装 elan。主目录不可写时，用环境变量 `MATHLIB_CACHE_DIR` 把 Mathlib 缓存放到可写目录；
- 部分赛道还有额外的数据准备步骤（如 `nmr` 要自己生成训练题），见赛道文档的「数据与接入」。

### 第 4 步：跑通基础 Agent，得到基线

在资料包根目录运行本赛道的基础 Agent（用数据包里的副本时，在 `data` 的上一级目录运行 `python data/<赛道名>/agent/run.py`，参数相同）。它默认通过 PyTRiO 的推理接口调用未训练的 Qwen3.5-4B，在训练集上按正式规则本地打分。光谱证认和核磁谱图结构解析默认用 64K 上下文的 `Qwen/Qwen3.5-4B`，其他赛道默认用 128K 上下文的 `Qwen/Qwen3.5-4B:peft:256k`：

```bash
python agents/<赛道名>/run.py --mode train --workers 8
```

输出的 `score` 与正式计分方式相同。这是未训练模型的基线，后训练的目标是超过它。训练模式在本地判分，不占用评测轮次，可以反复运行。

### 第 5 步：后训练

1. **准备训练数据**。来源不限：可以用赛道提供的训练题或样题，可以自己合成题目，也可以用任意外部模型（包括闭源 API）合成数据或生成蒸馏轨迹。测试题不得以任何形式用于训练。
2. **训练**。用 PyTRiO 的 Python SDK 训练 LoRA 权重，方法不限：SFT、RL 或两者结合，RL 可以用 `task.score()` 作为奖励，见 `sdk.md` 的「接入 RL 训练」。基座模型有两个版本：`Qwen/Qwen3.5-4B`（64K 上下文，训练单价较低）和 `Qwen/Qwen3.5-4B:peft:256k`（按规则最多用 128K 上下文）。按赛道选：
   - 光谱证认、核磁谱图结构解析：建议用 `Qwen/Qwen3.5-4B`。基础 Agent 在这两个赛道单次请求的输入最长约 7K 和 21K token，用不到 64K；
   - 论文搜索：两个版本都可以。基础 Agent 一半的作答输入超过 35K token，约 10% 超过 60K；用 64K 版本时，基础 Agent 会压缩较早的工具结果；
   - 形式化定理证明、桥梁结构设计：建议用 `Qwen/Qwen3.5-4B:peft:256k`。这两个赛道对话轮次多，基础 Agent 约 13% 的作答输入超过 48K token。

   在 64K 版本上训练的权重，运行除光谱证认以外的基础 Agent 时加 `--context-window 65536`，Agent 按 64K 压缩上下文、控制每轮的输出长度。
3. **记录**。用 SwanLab 记录全部训练阶段：`swanlab.init(project=...)` 开始一次实验，`swanlab.log({...})` 记录 loss 等指标。上传评测材料时要附上实验链接，链接须能被主办方打开。
4. **保存权重**。训练完成后调用 `save_weights_for_sampler` 保存权重，在 PyTRiO 的「权重」页 https://pytrio.com/checkpoints 复制权重路径。评测时把它作为模型名。
5. **自测**。把第 4 步命令加上 `--model "<PyTRiO 权重路径>"`（在 64K 版本上训练的，再加 `--context-window 65536`），可以在训练集上给训练好的模型打分。

### 第 6 步：正式评测

```bash
python agents/<赛道名>/run.py --mode test --model "<PyTRiO 权重路径>" --workers 8
```

- 每轮跑完全部测试题，每题独立作答多次，题数和作答次数见赛道页；
- 每队每天的轮次上限见赛道页（目前为 2 轮）。运行中断后，用同一个模型 ID 重新运行原命令可继续作答，不占用新轮次；
- 一轮内的全部作答必须使用同一个模型和同一套推理配置。启动后全程无人干预；
- 自己写 Agent 时，按 `sdk.md` 实现 `solve(task)`，创建环境时用 `Env("<赛道名>", mode="test", meta={"model_id": "<PyTRiO 权重路径>"})`。

### 第 7 步：上传补充材料，查看成绩

全部作答提交后，须在 24 小时内上传补充材料：

```
materials.zip
├── trajectories.jsonl   # SDK 自动生成的完整交互轨迹
├── materials.json       # {"model_id": "...", "swanlab": ["<实验链接>", ...], "training_data": "<训练数据的来源、规模、用了哪些外部模型>"}
└── agent/               # 能复现本轮推理的代码：提示词、自定义工具和 skill、推理参数
```

```bash
rsijudge upload <赛道名> <round_id> materials.zip --swanlab <实验链接>
```

平台判分完成、材料通过校验和审核后，公布本轮得分。排行榜取本队的最高单轮得分。逾期未上传或材料未通过审核的轮次作废。

### 审计

主办方会用隐藏测试数据，对每个赛道排名前 6 的队伍做测试审计。审计结果与该队的公开测试成绩差异较大时，主办方会通知队伍，并可能取消其参赛资格。请保留每个轮次使用的模型权重和 Agent 代码。

### 获取帮助

- 赛程和最新通知见平台的「公告」；
## topic paper_search
## 科研：论文搜索

### 赛道背景

科研人员经常需要凭零散线索找论文，这类线索的用词往往和论文原文不一致，还可能要先找到一篇相关论文，才能拿到下一步的线索，一次关键词检索通常找不全。本赛道要求选手对 Qwen3.5-4B 做后训练，让这个 4B 模型驱动的 Agent 学会"检索、阅读、核对、提交"这一过程。

### 赛道任务

给定一条研究需求或论文线索（Query），Agent 需要在无人干预的情况下，自主多轮调用工具，在固定论文库中找出满足 Query 全部条件的所有论文，并用 `submit` 一次性提交它们的 Paper ID。

- 论文库：2,221 篇 ACL 2026 论文，提供标题、作者和摘要，不含全文；
- 每条 Query 的答案是论文库中满足其全部条件的论文集合，可能是 1 篇，也可能是多篇，Agent 需要自己判断是否已经找全；
- 判断一篇论文是否满足条件，只依据它的标题、作者和摘要；
- Query 有中文也有英文，通常无法用原文一次检索命中：线索可能经过改写或模糊化，也可能需要先找到一篇中间论文，再从它的摘要里得到下一步的线索。

### 竞赛要求与限制

#### Agent 设计

- 推理时只能使用选手基于 Qwen3.5-4B 后训练得到的模型，不得调用其他任何模型（包括其他 LLM、embedding、reranker）或外部网络服务。
- Agent 必须接入 3 个官方工具：`search`、`get_paper`、`submit`。工具实现、BM25 索引和论文库由主办方统一提供，选手不得修改工具行为。
- 选手可以自行设计提示词、对话模板和上下文管理方式，也可以增加自定义工具或 skill，但需满足：
  - 只能通过官方工具访问论文库；自定义工具内部调用官方工具，同样计入预算；
  - 不得内置从论文库预先提取或加工的数据，例如标题列表、关键词表、自建索引；
  - 自定义工具不得调用任何模型，也不得作为子 Agent 执行任务；
  - skill 指事先写好的静态文本（如检索策略说明），由 Agent 按需载入上下文。
- 从输入到完成提交，必须由模型在一条交互轨迹中自主决定，不允许对同一道题多次采样后投票、择优或重试；
- 评测时每道题独立作答 8 次（见"评测流程"），各次作答之间不得传递任何信息；
- 一轮评测内的所有作答必须使用同一个模型和同一套推理配置；
- 启动评测后，需全程无人干预，所有作答必须自动完成，运行过程中不得人工插入消息、修改上下文、手动调用工具或代替模型提交；因运行环境故障（如推理服务崩溃、网络中断）导致某次作答未能提交时，可以重跑该次作答；
- 上下文大小限制为 128K，超出需要考虑压缩上下文；
- 每次作答最多调用 20 次 `search` 和 `get_paper`（含自定义工具内部的调用，`submit` 不计），用完后这两个工具返回 `BUDGET_EXCEEDED`，只能调用 `submit`；
- 每次作答只能成功调用一次 `submit`，调用后本次作答结束。

#### 训练要求

- 必须使用 PyTRiO 基于 Qwen3.5-4B 做后训练，方法不限，全部训练过程用 SwanLab（swanlab.cn）记录
- 训练数据来源不限：可以参考 `sample.csv` 中的样题，可以基于论文库自行合成 Query，也可以用任意外部模型（包括闭源 API）合成数据或生成蒸馏轨迹
- `test.csv` 中的 Query 不得以任何形式用于训练，包括无标签的自训练和测试时训练。

### 工具定义

官方工具都用 OpenAI function calling 格式的 JSON Schema 描述，如何设计工具提示词由选手决定。约定：

- 返回值都是 JSON 字符串；出错时返回 `{"error": {"code": "<错误码>", "message": "<说明>"}}`；
- 相同输入总是得到相同输出，便于复现和 RL 训练；
- 选手可以改写 `description` 文字，但不能改工具名、参数名和取值范围。

#### `search`：检索论文

用关键词在论文库的标题、作者和摘要上做 BM25 检索，返回最相关论文的基础信息和一句命中片段。

入参：

- `query`：英文关键词，1-300 字符。

返回值：

- `query`：本次检索词
- `results`：检索结果，按相关度从高到低排列，最多 30 篇；没有命中时为空列表。每条结果包括：
  - `paper_id`：论文 ID，形如 `2026.acl-long.123`
  - `title`：论文标题
  - `authors`：完整作者姓名列表，按署名顺序
  - `snippet`：标题、作者和摘要中与 query 重合词最多的一句，最多 200 字符

#### `get_paper`：读取论文

返回一篇论文的标题、作者和完整摘要。

入参：

- `paper_id`：论文 ID。

返回值：

- `paper_id`：论文 ID
- `title`：论文标题
- `authors`：完整作者姓名列表，按署名顺序
- `abstract`：完整摘要

#### `submit`：提交答案

提交本次作答的最终答案，调用成功后本次作答结束。

入参：

- `paper_ids`：一个或多个 Paper ID 构成的列表，1-20 个，不分先后。每个 ID 都必须在本次作答此前的工具结果中出现过。

出参：

```json
{"status": "accepted", "paper_ids": ["2026.acl-long.583", "2026.acl-long.625"], "message": "答案已记录，本题交互结束。"}
```

### 数据与接入

- 数据：论文库（2,221 篇论文的标题、作者和摘要）、`sample.csv`（25 道样题及答案，用来了解题型和调试 Agent）、`test.csv`（100 道测试题，答案只保存在评测平台）。样题比测试题容易，测试题以多跳和需要找全的题为主；
- 接入：数据下载、工具调用、提交答案和记录轨迹都通过评测 SDK 完成，SDK 用 `pip install rsijudge` 安装。参赛步骤见资料包中的 `guide.md`，SDK 用法见 `sdk.md`。

| 项目 | 本赛道配置 |
| --- | --- |
| 赛道名 | `paper_search` |
| 准备数据 | `rsijudge download paper_search`（检索索引在首次使用时自动构建，约 0.3 秒，不需要额外步骤） |
| 创建环境 | 样题调试：`Env("paper_search", mode="train", attempts=8)`；正式评测：`Env("paper_search", mode="test", meta={"model_id": "<PyTRiO 权重路径>"})` |
| 题目输入 | `task.input["query"]`，即 Query 原文；`task.attempt` 是本次作答的序号（0-7） |
| 官方工具 | `search(query)`、`get_paper(paper_id)`、`submit(paper_ids)`，Schema 由 `task.tool_schemas` 提供 |
| 训练模式打分 | `task.score()`，返回本次作答的 Jaccard 系数；自己合成的数据用 `env.task({"query": ...}, answer={"paper_ids": [...]})` 创建 |
| 轨迹检查 | `rsijudge validate <轨迹文件> --expected 800` |

- 资料包中的 `agents/paper_search/` 是主办方提供的基础 Agent（未训练的 Qwen3.5-4B 加提示词），`rsijudge download paper_search` 下载的数据包里也有一份（`data/paper_search/agent/`）。它默认调用 PyTRiO 的推理接口，选手可以修改或重写。

### 评测流程与计分规则

#### 评测流程

1. 启动评测时声明本轮使用的模型 ID，SDK 自动申请轮次。每道题独立作答 8 次，100 题共 800 次作答，打乱顺序逐次分发，每次作答由 Agent 调用 `submit` 提交答案。每队每天最多 2 轮，在同一轮次有效期内继续评测，不会额外占用轮次额度；
2. 800 次作答全部提交后，平台自动判分，分数暂不公开；
3. 轮次完成后，须在 24 小时内上传补充材料。材料被驳回后，可在截止时间前重新上传。材料通过审核且判分完成后，平台公布本轮得分。逾期未上传或未通过审核的轮次将被作废。
4. 主办方会用隐藏测试数据，对本赛道排名前 6 的队伍做测试审计。审计结果与该队的公开测试成绩差异较大时，主办方会通知队伍，并可能取消其参赛资格。请保留每个轮次使用的模型权重和 Agent 代码。

#### 计分

每次作答的得分为提交集合与标准答案集合的 Jaccard 系数，即两者交集的大小除以两者并集的大小：

> 作答得分 = |提交 ∩ 标准答案| / |提交 ∪ 标准答案|

单题得分 = 该题 8 次作答得分的平均，未提交的作答记 0 分；单轮得分 = 100 道题单题得分之和，满分 100。平台只公布单轮总分，不公布逐题得分。队伍可以完成多个评测轮次。采用最高分规则时，排行榜取有效轮次中的最高得分。

#### 补充材料

打包成一个 zip，用 `rsijudge upload paper_search <round_id> materials.zip --swanlab <链接> [--note <备注>]` 上传：

```
materials.zip
├── trajectories.jsonl   # 本轮 800 次作答的完整交互轨迹，SDK 自动生成的原文件
├── materials.json       # {"model_id": "...", "swanlab": ["<实验链接>", ...], "training_data": "<训练数据的来源、规模、用了哪些外部模型>"}
└── agent/               # 能复现本轮推理的 Agent 代码：提示词、自定义工具和 skill、推理参数
```

- `model_id` 须与启动评测时声明的一致；
- SwanLab 记录须覆盖所有训练阶段；
- `--swanlab` 填本轮模型的训练曲线链接，须是 `materials.json` 中 `swanlab` 列表的一项；
- `--note` 选填，最多 500 字，只有本队和主办方可见；
- 平台自动校验轨迹格式、作答是否齐全、轨迹中的提交与平台记录是否一致，材料通过审核且判分完成后，平台公布本轮得分。
## agent README
# 论文搜索 · 基础 Agent

未训练的 Qwen3.5-4B 加系统提示词和一个工具调用循环，作为选手的起点。可以直接修改或重写。

- `run.py`：工具调用循环、上下文管理和命令行入口
- `prompts/system.md`：系统提示词

## 运行

在资料包根目录运行。`rsijudge download paper_search` 下载的数据包里也有同样的 Agent（`data/paper_search/agent/`）。完整的参赛步骤见 `guide.md`。

1. 安装 SDK 并下载数据。先在平台的「队伍」页生成队伍令牌，登录时粘贴：

   ```bash
   pip install rsijudge openai
   rsijudge login --url https://rsi-judge.115.zone
   rsijudge download paper_search
   ```

2. 设置 PyTRiO 的 API Key（PyTRiO 控制台「总览」页）。基础 Agent 默认调用 PyTRiO 的 OpenAI 兼容推理接口和 Qwen3.5-4B 基座（`Qwen/Qwen3.5-4B:peft:256k`，128K 上下文）：

   ```bash
   export PYTRIO_API_KEY=<你的 API Key>
   ```

   换用 vLLM、SGLang 等自己部署的推理服务时，加 `--base-url`、`--api-key` 和 `--model`，并按推理框架的文档开启 Qwen 的工具调用解析。

3. 在25 道样题上按正式规则（每题 8 次）本地打分，得到未训练模型的基线：

   ```bash
   python agents/paper_search/run.py --mode train --workers 8
   ```

   输出里的 `score` 与正式计分方式相同：每题取 8 次作答 Jaccard 的平均，再对各题求和。

4. 正式评测。`--model` 填 PyTRiO「权重」页里训练好的权重路径，它同时作为本轮声明的模型 ID：

   ```bash
   python agents/paper_search/run.py --mode test --model "<PyTRiO 权重路径>" --workers 8
   ```

## 设计

- 每次作答一条独立对话：系统提示词 + Query 原文，工具 Schema 直接用 `task.tool_schemas`。
- 模型没有调用工具就结束回复时，追加一条固定提醒（与题目无关），最多两次；如果是思考超出输出长度上限、什么都没输出，提醒改为要求缩短思考、先调用工具。仍不提交则本次作答记 0 分。
- 工具调用次数用完后（工具返回 `BUDGET_EXCEEDED`），之后只提供 `submit` 一个工具并提醒提交，最多再给 2 轮，仍不提交就结束本次作答。
- 用流式请求调用推理服务，长时间思考时连接不会被断开。
- 发给推理服务的消息去掉历史思考内容。上下文长度默认 128K（`--context-window`，即规则上限）；模型名是 64K 版本的 `Qwen/Qwen3.5-4B` 时自动为 64K，在它上面训练的权重要加 `--context-window 65536`。估算长度（每 3.5 个字符计 1 个 token，含工具定义）超过 0.9 ×（上下文长度 − min(`--max-tokens`, 8192)）时（`--context-limit`），较早的工具结果替换为占位符，只保留最近 8 条原文，仍超长就依次只保留 4、2、1 条；每轮的 `max_tokens` 也不超过上下文的剩余长度。推理服务仍以 HTTP 400 拒绝时，按更小的阈值再压缩一次重试，仍失败就结束本次作答。保存的轨迹始终是完整对话。
- 采样参数默认 temperature 0.6、top_p 0.95，可用命令行参数调整；正式评测时写进开轮声明的 `meta.sampling`。
## run.py head
"""论文搜索赛道的基础 Agent：未训练的 Qwen3.5-4B + 系统提示词 + 工具调用循环。

默认调用 PyTRiO 的 OpenAI 兼容推理接口（https://pytrio.com/api/openai/v1），API Key 从环境变量 PYTRIO_API_KEY 读取。
换用 vLLM、SGLang 等自己部署的推理服务时，用 --base-url 和 --api-key 指定。在资料包根目录运行：

    # 未训练的基座模型，在训练集上按正式规则（每题 8 次）本地打分
    python agents/paper_search/run.py --mode train --workers 8

    # 正式评测：--model 填 PyTRiO「权重」页里的权重路径
    python agents/paper_search/run.py --mode test --model "<PyTRiO 权重路径>" --workers 8

选手可以直接修改或重写本文件。参赛步骤见 guide.md，规则见 topics/paper_search.md，SDK 用法见 sdk.md。
"""

from __future__ import annotations

import argparse
import json
import os
from pathlib import Path
from types import SimpleNamespace

from openai import BadRequestError, OpenAI

from rsijudge import Env

PYTRIO_BASE_URL = "https://pytrio.com/api/openai/v1"  # PyTRiO 的 OpenAI 兼容推理接口
HERE = Path(__file__).parent
SYSTEM_PROMPT = (HERE / "prompts" / "system.md").read_text(encoding="utf-8")

# 模型没有调用工具就结束回复时，追加这条固定提醒，最多两次。提醒内容与题目无关，不提供任何线索。
REMINDER = "You have not submitted an answer yet. Continue searching if needed, then call submit with the paper IDs you have verified."
TRUNCATED_REMINDER = "Your last reply was cut off by the output length limit before any tool call. Think less, then call search or get_paper right away, or submit the paper IDs you have verified."
MAX_REMINDERS = 2
MAX_TURNS = 32  # 工具上限 20 次，另留出提交和提醒的轮次
# 工具次数用完后，模型常常继续调用工具、反复收到 BUDGET_EXCEEDED，直到耗尽 MAX_TURNS。
# 第一次收到 BUDGET_EXCEEDED 后只提供 submit 工具，追加这条提醒，最多再给 FINAL_TURNS 轮，仍未提交就结束。
BUDGET_REMINDER = "You have used up all your tool calls. Only submit is available now: call submit with the paper IDs you have verified."
FINAL_TURNS = 2

# 上下文管理。推理服务的上下文长度（输入加输出）默认 128K，即赛道规则的上限；64K 版本的基座 Qwen/Qwen3.5-4B
# 和在它上面训练的权重是 64K，用 --context-window 65536（模型名是 Qwen/Qwen3.5-4B 时自动设置，权重路径看不出基座，要手动指定）。
# 估算的输入长度超过阈值时，把较早的工具结果换成占位符，保留最近 8 次的原文，仍超长就依次只保留 4、2、1 次。
# 每轮的 max_tokens 也按剩余长度压低，避免输入加 max_tokens 超出上下文长度、被推理服务拒绝（HTTP 400）。
CONTEXT_WINDOW = 131_072
SMALL_CONTEXT_MODELS = {"Qwen/Qwen3.5-4B": 65_536}
KEEP_RECENT_TOOL_RESULTS = (8, 4, 2, 1)
ELIDED = '{"note": "earlier tool result omitted to save context"}'


def budget_exceeded(result) -> bool:
    """官方工具的返回是否为「工具调用次数已用完」（BUDGET_EXCEEDED）。result 是 call_tool 的字符串或 call_tool_content 的列表。"""
    text = result[0].get("text", "") if isinstance(result, list) and result else result
    try:
        error = json.loads(text).get("error")
    except (TypeError, ValueError, AttributeError):
        return False
    return isinstance(error, dict) and error.get("code") == "BUDGET_EXCEEDED"


def complete(client: OpenAI, **kwargs) -> SimpleNamespace:
    """流式请求，拼成完整回复。长时间思考时连接一直有数据，不会被推理服务当成超时断开
    （例如 PyTRiO 的非流式请求约 10 分钟后会断开）。返回 message（content、tool_calls、reasoning_content）和 finish_reason。"""
    content, reasoning, calls, finish = [], [], {}, None
    for chunk in client.chat.completions.create(stream=True, **kwargs):
        if not chunk.choices:
            continue
        choice = chunk.choices[0]
        delta = choice.delta
        if delta.content:
            content.append(delta.content)
        extra = getattr(delta, "model_extra", None) or {}
        piece = getattr(delta, "reasoning_content", None) or extra.get("reasoning_content") or extra.get("reasoning")
        if piece:
            reasoning.append(piece)
        for tc in delta.tool_calls or []:
            call = calls.setdefault(tc.index, {"id": "", "name": "", "arguments": ""})
            if tc.id:
                call["id"] = tc.id
            if tc.function and tc.function.name:
                call["name"] += tc.function.name
            if tc.function and tc.function.arguments:
                call["arguments"] += tc.function.arguments
        if choice.finish_reason:
            finish = choice.finish_reason
    tool_calls = [SimpleNamespace(id=c["id"], function=SimpleNamespace(name=c["name"], arguments=c["arguments"]))
                  for _, c in sorted(calls.items())]
    message = SimpleNamespace(content="".join(content), tool_calls=tool_calls or None,
                              reasoning_content="".join(reasoning) or None, model_extra={})
    return SimpleNamespace(message=message, finish_reason=finish)


def estimate_tokens(messages: list[dict]) -> int:
    # 粗略估算：按每 3.5 个字符 1 个 token 计。实测本赛道的对话（英文为主）约 3.9 个字符 1 个 token，留出余量
    return len(json.dumps(messages, ensure_ascii=False)) * 2 // 7


def _sendable_call(call: dict) -> dict:
    """参数不是合法 JSON 的工具调用（常见于输出被截断）原样回传会被推理服务拒绝（400），发请求时换成空参数。
    SDK 已经把这次调用作为 INVALID_ARGUMENT 返回给模型；保存的轨迹仍是模型的原始输出。"""
    try:
        json.loads(call["function"].get("arguments") or "{}")
        return call
    except ValueError:
        return {**call, "function": {**call["function"], "arguments": "{}"}}


def to_request(messages: list[dict], tools: list[dict], limit: int) -> tuple[list[dict], int]:
    """生成发给推理服务的消息：去掉历史思考内容，超长时省略较早的工具结果。
    返回消息和估算的输入长度（含工具定义）。保存轨迹时仍用完整的 messages。"""
    request = []
    for m in messages:
        m = dict(m)
        m.pop("reasoning_content", None)
        if m.get("tool_calls"):
            m["tool_calls"] = [_sendable_call(c) for c in m["tool_calls"]]
        request.append(m)
    schema = estimate_tokens(tools)
    for keep in KEEP_RECENT_TOOL_RESULTS:
        if estimate_tokens(request) + schema <= limit:
## sdk.md head
## 评测 SDK 使用说明

> 设计细节、上游平台接口和赛道插件接口见 `rsijudge/DESIGN.md`。

所有赛道都通过同一个评测 SDK 接入。接入评测 SDK 时，选手通过 `solve(task)` 组织 Agent 的单次作答流程：领取题目，运行自己的 Agent，把模型发起的工具调用交给 SDK 执行。登录、领取题目、提交、轨迹记录和中断后继续评测都由 SDK 完成，Agent 用什么框架都可以。

从注册到提交的参赛步骤见 `guide.md`。各赛道特有的内容（赛道名、题目输入字段、官方工具、答案格式、数据准备）见 `topics/` 下对应的赛道文档。下文以论文搜索（赛道名 `paper_search`）为例。

### 概念

| 概念 | 说明 | 示例 |
| --- | --- | --- |
| 赛道 | 比赛中的一个评测方向，例如论文搜索 | `paper_search` |
| 轮次 | 一次完整评测：跑完某个赛道的全部测试题，每题作答若干次（次数由平台设定） | `round_id`，由平台生成 |
| 题目 | 轮次中的一道题 | `task_id`（论文搜索中即 `query_id`） |
| 作答 | 一道题的一次独立作答，从零开始、单独提交 | `task.attempt`，从 0 起 |
| 答案 | 一次作答的最终提交，格式由赛道定义 | `{"paper_ids": ["2026.acl-long.583"]}` |

单题得分取该题各次作答得分的平均，单轮得分为各题得分之和。

### 上手步骤

#### 1. 安装

SDK 从 PyPI 安装到 Python 环境中（Python ≥ 3.9；PyTRiO 的 SDK 需要 Python ≥ 3.10，建议直接用 3.10 及以上）：

```bash
pip install rsijudge          # 光谱证认：pip install 'rsijudge[spectra]'；核磁谱图：pip install 'rsijudge[nmr]'
rsijudge --version            # 确认安装成功
```

RL 训练用到多个进程或多台机器时，每个环境都要安装。

#### 2. 登录

报名审批通过后，在平台网页的「队伍」页生成队伍令牌，然后运行：

```console
$ rsijudge login --url https://rsi-judge.115.zone
队伍令牌（在平台网页上获取）：<粘贴令牌，输入时不显示>
登录成功：示例队伍（比赛 ai4s-2026），登录信息已保存到 ~/.rsijudge/credentials.json
```

- 只需登录一次，之后 SDK 自动使用保存的令牌和平台地址；同一比赛的所有赛道共用一个令牌；
- `--url` 是评测平台的地址。SDK 0.1.2 起默认就是这个地址；0.1.1 必须写 `--url`，否则下载、准备和评测都连不上平台。也可以设置环境变量 `RSIJUDGE_URL`；
- 在服务器、容器或训练集群上不方便交互时，可以运行 `rsijudge login --token <令牌>`，或者设置环境变量 `RSIJUDGE_TOKEN=<令牌>`；
- 令牌全队共用，不要提交到公开仓库。

#### 3. 准备赛道数据

```bash
rsijudge download <赛道名>   # 下载并校验赛道数据
rsijudge prepare <赛道名>    # 只有赛道文档要求时才需要，论文搜索不需要
```

数据包里除了赛道数据，还有本赛道的基础 Agent（`agent/`）和赛道文档、SDK 说明、参赛指南（`docs/`）。

之后在资料包根目录下运行程序（资料包的下载地址见 `guide.md`），SDK 默认从 `./data/<赛道名>` 读取数据，每个赛道一个子目录。数据放在别处时，命令行加 `--data-dir <目录>`，创建 `Env` 时传入 `data_dir="<目录>"`；也可以设置环境变量 `RSIJUDGE_DATA_DIR=<根目录>`，SDK 会读 `<根目录>/<赛道名>`。

#### 4. 编写 `solve(task)`

`solve` 收到的 `task` 对象是一道题的一次作答，提供题目输入、官方工具和本次作答的状态：

| 用法 | 说明 |
| --- | --- |
| `task.input` | 题目输入，字段由赛道定义，如论文搜索为 `task.input["query"]` |
| `task.task_id` / `task.attempt` | 题目 ID 和作答序号（从 0 起），一般用不到 |
| `task.tool_schemas` | 官方工具（含 `submit`）的 Schema，OpenAI function calling 格式，直接交给模型 |
| `task.call_tool(name, arguments)` | 执行模型发起的工具调用。`arguments` 可以是 JSON 字符串或字典；返回 JSON 字符串，原样作为 tool 消息交回模型 |
| `task.call_tool_content(name, arguments)` | 同上，但返回 tool 消息的 `content`：工具结果带图片时为消息片段列表，见下文"工具返回图片的赛道" |
| `task.input_image_parts()` | 题目输入附带的图片（消息片段列表），放进第一条 user 消息；没有图片的赛道返回空列表 |
| `task.submitted` | 模型是否已经成功调用 `submit` |
| `task.save_messages(messages, tools=...)` | 本题结束前把完整的对话交给 SDK，用于生成轨迹 |

下面的例子用 `openai` Python 包调用 PyTRiO 的 OpenAI 兼容推理接口，实现一个基本的工具调用循环。换用 vLLM、SGLang 等自己部署的推理服务时，改 `base_url` 和 `api_key` 即可：

```python
import json
import os

from openai import OpenAI

client = OpenAI(base_url="https://pytrio.com/api/openai/v1",          # PyTRiO 的推理接口
                api_key=os.environ["PYTRIO_API_KEY"])                  # PyTRiO 控制台「总览」页的 API Key
MODEL = "<PyTRiO 权重路径>"                                              # 「权重」页复制的权重路径
SYSTEM_PROMPT = open("agent/prompts/system.md", encoding="utf-8").read()
MAX_TURNS = 50


def solve(task):
    tools = task.tool_schemas
    messages = [
        {"role": "system", "content": SYSTEM_PROMPT},
        {"role": "user", "content": task.input["query"]},  # 按赛道文档填入题目输入
    ]
    for _ in range(MAX_TURNS):
        reply = client.chat.completions.create(
            model=MODEL, messages=messages, tools=tools, temperature=0.6,
        ).choices[0].message

## system prompt
You are a literature search agent working over a fixed corpus of 2,221 ACL 2026 papers. Each paper has only a title, an author list, and an abstract.

Your task: find ALL papers in the corpus that satisfy every condition in the user's request, then submit their paper IDs.

Tools
- search(query): BM25 keyword search over titles, authors and abstracts. Use short English keywords, even when the request is written in Chinese. Returns up to 30 papers, each with a one-sentence snippet.
- get_paper(paper_id): returns the title, authors and full abstract of one paper.
- submit(paper_ids): submit your final answer. You can submit successfully only once; after that the task ends.

How to work
1. Break the request into separate conditions. If it refers to an intermediate paper or entity (for example "the benchmark used by the paper that ..." or "the first author of the paper that ..."), find that paper first, read its abstract, and identify the entity before searching for the final answers.
2. Search several times with different keyword combinations: names, abbreviations, full names, synonyms, and author names. One search is rarely enough.
3. Judge each candidate only by its title, authors and abstract. Call get_paper whenever the snippet is not conclusive. A paper counts only if its title or abstract explicitly supports every condition. Generic wording such as "several benchmarks" does not count as naming a specific benchmark.
4. The answer may be one paper or several. Missing a correct paper and including a wrong one both lose points, so submit every paper you have verified and nothing else. Pay attention to whether the request asks you to exclude the intermediate paper.
5. You may call search and get_paper at most 20 times in total. Stop when new searches no longer surface new candidates, then call submit. If a tool says the budget is exhausted, call submit immediately.
6. Every submitted ID must have appeared in your own tool results for this request.
