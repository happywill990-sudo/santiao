# 备份前自检清单

每次 `git add` / `git commit` / `git push` 前，先过一遍这张表。

## 先看本次将要提交什么

```bash
git status --short
git diff --cached --name-status
```

如果这两步都没看，就先别 push。

---

## 一、敏感信息检查

确认 **没有** 把下面这些内容带上去：

- API Key / Token / Secret / Password
- `TOOLS.md`
- `.env` / `.env.*`
- SSH 私钥、证书、cookie、session 文件
- 含鉴权信息的配置文件

### 快速检查命令

```bash
git diff --cached | grep -Ei 'token|secret|apikey|api_key|password|authorization|bearer|cookie' || true
```

如果 grep 打出可疑内容，先停下来检查。

---

## 二、运行时垃圾检查

确认 **没有** 把这些运行时内容带上去：

- `.openclaw/`
- `.clawhub/`
- `logs/`
- `*.log`
- `*.tar.gz`
- 临时测试文件
- 缓存文件
- 大体积导出文件

### 快速检查命令

```bash
git status --short --ignored
```

重点确认这些东西还处于忽略状态，而不是被 staged。

---

## 三、记忆文件检查

`memory/*.md` 可以备份，但先过脑子：

- 有没有不该上云的私人内容
- 有没有一次性临时信息
- 有没有设备码、配对码、链接、口令
- 有没有外部服务账号细节

原则：
- **长期有价值** 的内容再备份
- **短期敏感** 的内容尽量别进仓库

---

## 四、只提交必要文件

优先提交这些：

- `AGENTS.md`
- `SOUL.md`
- `USER.md`
- `IDENTITY.md`
- `MEMORY.md`
- 合适的 `memory/*.md`
- `scripts/`
- `skills/`
- 说明文档

不确定的文件，先不要 add。

### 推荐做法

```bash
git add <明确想提交的文件>
```

尽量少用不加检查的：

```bash
git add .
```

---

## 五、提交前最后确认

```bash
git diff --cached --stat
git diff --cached
```

最后问自己 3 个问题：

1. 这里面有没有密钥/口令/凭证？
2. 这里面有没有日志/缓存/临时垃圾？
3. 这些内容如果公开给未来的自己看，会不会觉得不该进仓库？

只要有一个答案不稳，就先别 push。

---

## 六、推荐提交流程

```bash
git status --short
git add <明确文件>
git diff --cached --name-status
git diff --cached
./scripts/pre-push-check.sh
git commit -m "<清晰提交信息>"
git push
```

---

## 七、发现误提交怎么办

如果只是 `git add` 了，还没 commit：

```bash
git restore --staged <file>
```

如果已经 commit，但还没 push：

```bash
git reset --soft HEAD~1
```

如果已经 push 了敏感内容：

- 立刻告诉我
- 不要只靠“删文件再提交”自我安慰
- 应该按敏感信息泄露来处理：
  - 撤销仓库中的敏感内容
  - 轮换 token / secret / password
  - 必要时重写历史

---

## 当前仓库特别注意

这个仓库里尤其要小心：

- `TOOLS.md`
- `.openclaw/`
- `logs/`
- 各种配对码、Gateway Token、飞书/Telegram/模型密钥
- `memory/` 里的临时追踪文件

结论：
**先看 diff，再 push。**
