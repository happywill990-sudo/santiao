# santiao

三条的工作区备份仓库。

## 包含内容
- 核心人格/设定文件：`SOUL.md`、`AGENTS.md`、`USER.md`、`IDENTITY.md`
- 长期记忆与部分日记：`MEMORY.md`、`memory/*.md`
- 本地脚本：`scripts/`
- 自建/整理过的 skills：`skills/`

## 不包含内容
出于安全和降噪考虑，以下内容默认不入库：
- 运行时状态与缓存：`.openclaw/`、`.clawhub/`
- 日志与临时产物：`logs/`、`*.log`、`*.tar.gz`
- 本地敏感配置：`TOOLS.md`、`.env*`
- 各类生成型/追踪型文件：部分 `memory/*.json`、`memory/*.txt`、`memory/*.log`

## 用途
这个仓库用于：
- 备份三条自己的关键文件
- 备份脚本和技能代码
- 在机器故障或误操作后快速恢复

## 约定
提交时优先保证：
- 安全：不把密钥、token、运行缓存推上远端
- 可恢复：核心文档、脚本、技能优先入库
- 可读：提交信息尽量直接明确

## 备份前自检
备份或推送前，先看：
- `BACKUP_CHECKLIST.md`
- `scripts/pre-push-check.sh`

核心原则就一句：**先看 staged diff，再 push。**

### 快速使用
```bash
./scripts/pre-push-check.sh
```
