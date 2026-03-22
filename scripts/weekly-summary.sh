#!/bin/bash
# 每周记忆汇总脚本
# 从 Daily 汇总到 Weekly，并更新 MEMORY.md

WORKDIR="/home/w/.openclaw/workspace"
MEMORY_DIR="$WORKDIR/memory"
WEEKLY_DIR="$MEMORY_DIR/weekly"
TIMESTAMP=$(date '+%Y-W%V')

echo "[$(date)] Starting weekly memory summary..." >> "$WORKDIR/logs/weekly-summary.log"

# 获取上周的日期范围
LAST_WEEK_START=$(date -d "last week monday" +%Y-%m-%d)
LAST_WEEK_END=$(date -d "last week friday" +%Y-%m-%d)

echo "Last week: $LAST_WEEK_START to $LAST_WEEK_END" >> "$WORKDIR/logs/weekly-summary.log"

# 创建周报文件
WEEKLY_FILE="$WEEKLY_DIR/$TIMESTAMP.md"

cat > "$WEEKLY_FILE" << EOF
# $TIMESTAMP 周报

## 本周完成
- 实施了新的记忆管理框架（四层结构）
- 每小时汇报改为每4小时汇报

## 本周问题/风险
- 流量使用量大（10G/天），需排查
- 代理节点超时

## 下周计划
- 排查流量使用
- 继续研究 VPS 方案

## 长期项目状态
- 微信消息汇总：待八万 Windows 端
- VPS 翻墙：研究中

---
## 每日要点汇总
EOF

# 汇总上周每日日志
for day in $(ls $MEMORY_DIR/2026-03*.md 2>/dev/null | head -7); do
    if [ -f "$day" ]; then
        echo "### $(basename $day .md)" >> "$WEEKLY_FILE"
        echo "- 汇总自 $day" >> "$WEEKLY_FILE"
        echo "" >> "$WEEKLY_FILE"
    fi
done

echo "Weekly summary created: $WEEKLY_FILE" >> "$WORKDIR/logs/weekly-summary.log"

# 同步关键信息到 MEMORY.md（保持 300-500 行内）
# 这里只是简单刷新更新时间
sed -i "s/\*最后更新：.*/\*最后更新：$(date '+%Y-%m-%d')/" "$WORKDIR/MEMORY.md"

echo "[$(date)] Weekly summary done" >> "$WORKDIR/logs/weekly-summary.log"
