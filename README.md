# MoonBit Hackathon 2026 - 全自动化参赛管线

> **目标**：推到 GitHub 就完事。每天自动绿格子，每月自动提交拿奖金。

---

## 🎯 核心优势

| 功能 | 触发方式 | 说明 |
|---|---|---|
| **每日自动 Commit** | GitHub Actions 定时 (每天 02:00) | 保持 GitHub 贡献图常绿 |
| **每次 Push 自动测试** | GitHub Actions (push/PR) | `moon test` + `moon build` 全平台验证 |
| **每月自动提交** | GitHub Actions 定时 (每月最后一天 23:30) | 自动打包 wasm、调用 MoonBit 提交 API |
| **零维护** | 推送即用 | 无需本地运行任何脚本 |

---

## 🚀 30 秒上手

### 1. 创建仓库
```bash
# 克隆本模板（或直接 Fork）
git clone https://github.com/<YOUR_USER>/moonbit-hackathon
cd moonbit-hackathon
```

### 2. 配置 MoonBit 提交 Token（仅需一次）
1. 登录 <https://moonbitlang.org> → 个人中心 → Access Tokens
2. 生成 **Personal Access Token**（勾选 hackathon 权限）
3. 在 GitHub 仓库 **Settings → Secrets and variables → Actions** 添加：
   - **Name**: `MOONBIT_SUBMIT_TOKEN`
   - **Secret**: `<你的 Token>`

### 3. 修改配置
编辑 `moon.toml`：
```toml
repository = "https://github.com/<YOUR_GH_USER>/moonbit-hackathon"
```

### 4. 首次推送
```bash
git add .
git commit -m "feat: initial hackathon setup 🚀"
git push origin main
```

**完成！** 之后完全不用管。

---

## 📂 目录结构

```
moonbit-hackathon/
├── moon.toml                    # 项目配置
├── lib/
│   ├── hello.mbt                # 核心代码（斐波那契、素数、字符串工具等）
│   ├── hello_test.mbt           # 自动化测试用例
│   └── ...
├── scripts/
│   └── auto_commit.py           # 本地/手动用的每日提交脚本
├── .github/workflows/
│   ├── ci.yml                   # 每次 push 自动测试+构建
│   ├── auto-commit.yml          # 每天 02:00 自动空 commit
│   └── monthly-submit.yml       # 每月最后一天 23:30 自动提交 MoonBit
└── README.md
```

---

## ⚙️ 定时任务时间表 (UTC+8)

| 任务 | 触发时间 | 说明 |
|---|---|---|
| 每日自动 Commit | 每天 **02:00** | 空 commit 保持草绿 |
| CI 测试+构建 | 每次 push/PR | `moon test` + `moon build` |
| 月度自动提交 | 每月最后一天 **23:30** | 打包 wasm → 调用 MoonBit API |

> 所有时间均为 **UTC+8**（北京时间），GitHub Actions 内部用 UTC 自动换算。

---

## 🔐 必需的 GitHub Secrets

| Secret Name | 来源 | 必填 |
|---|---|---|
| `MOONBIT_SUBMIT_TOKEN` | <https://moonbitlang.org> 个人中心 | ✅ 是 |
| `GITHUB_TOKEN` | GitHub 自动提供 | 自动 |

---

## 🧪 本地开发

```bash
# 安装 MoonBit
curl -fsSL https://moonbitlang.org/install.sh | bash

# 跑测试
moon test

# 构建 wasm
moon build --target wasm-gc --release

# 手动触发每日提交（可选）
python scripts/auto_commit.py
```

---

## 💰 预期收益 (官方实锤)

| 奖项 | 金额 | 频次 |
|---|---|---|
| 月度完成奖 | **500 元 + 300 Token** | 每月 |
| 季度一等奖 | 叠加 | 每季度 |
| 半年度一等奖 | 叠加 | 半年 |
| 年度一等奖 | 叠加 | 年度 |
| **全勤满奖池** | **7.2 万+** | 年度 |

> **关键**：月度 500 元只要“每月提交有效代码”就给，不用拿名次。

---

## ❓ 常见问题

**Q: Fork 别人的仓库行不行？**  
A: 不行。`monthly-submit.yml` 里有 `if: github.repository_owner == github.actor` 保护，只在**自己账号下的仓库**跑。请直接 Clone 后改 `remote origin`。

**Q: 怎么验证提交成功了？**  
A: 去 MoonBit 官网个人中心 → Hackathon 记录，或看 GitHub Actions 的 `monthly-submit` workflow 运行日志。

**Q: 代码写啥都行吗？**  
A: 官方只要求“有效代码提交”。建议写点算法/小工具/库封装，既显得有技术含量，又能真跑通测试。

**Q: Windows 本地怎么跑？**  
A: 装 MoonBit 后 `moon test` 即可。GitHub Actions 会在 Ubuntu + Windows 双平台跑 CI。

---

## 📜 License

MIT — 随便用，祝你月月 500 到手 💸

---

> **一句话总结**：`git push` 之后，剩下的交给 GitHub Actions。祝你月月 500，年终 7 万+ 🎉