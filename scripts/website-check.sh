#!/bin/bash
# 网站检测定时任务

export PATH="/home/w/.npm-global/bin:/usr/local/bin:/usr/bin:/bin"
export NODE_PATH="/home/w/.npm-global/lib/node_modules"

WORKDIR="/home/w/.openclaw/workspace"
LOGDIR="$WORKDIR/logs"
TIMESTAMP=$(date '+%Y-%m-%d %H:%M:%S')

mkdir -p "$LOGDIR"

# 目标网站
URL="https://ddshop1.bfnmn.cn/h5/3.html#/pages/index/index"
STATIC_BASE="https://ddshop1.bfnmn.cn/h5/static"

echo "[$TIMESTAMP] Starting website check..." >> "$LOGDIR/website-check.log"

# 检测函数 - 使用代理
check_url() {
    local url=$1
    local code=$(curl -x socks5h://127.0.0.1:7897 -sI "$url" -w "%{http_code}" -o /dev/null --max-time 15)
    echo "$code"
}

# 检测各项
HTML_CODE=$(check_url "https://ddshop1.bfnmn.cn/h5/3.html")
CSS_CODE=$(check_url "$STATIC_BASE/index.2da1efab.css")
JS1_CODE=$(check_url "$STATIC_BASE/js/chunk-vendors.a5092f97.js")
JS2_CODE=$(check_url "$STATIC_BASE/js/index.1d7cb9dc.js")

# 构建消息
if [ "$HTML_CODE" = "200" ] && [ "$CSS_CODE" = "200" ] && [ "$JS1_CODE" = "200" ] && [ "$JS2_CODE" = "200" ]; then
    STATUS="✅ 正常"
    DETAILS="• 首页: $HTML_CODE
• CSS: $CSS_CODE  
• JS(vendors): $JS1_CODE
• JS(index): $JS2_CODE"
else
    STATUS="⚠️ 异常"
    DETAILS="• 首页: $HTML_CODE
• CSS: $CSS_CODE
• JS(vendors): $JS1_CODE
• JS(index): $JS2_CODE"
fi

MSG="🐟 网站检测报告 ($TIMESTAMP)

**网站：** ddshop1.bfnmn.cn

**状态：** $STATUS

**检测结果：**
$DETAILS"

echo "[$TIMESTAMP] Sending report..." >> "$LOGDIR/website-check.log"

# 发送报告
OUTPUT=$(/home/w/.npm-global/bin/openclaw message send \
  --channel feishu \
  --target ou_752bd52da7f476505c1fea7362c9b98c \
  --message "$MSG" 2>&1)

if echo "$OUTPUT" | grep -q "✅"; then
    echo "[$TIMESTAMP] Report sent successfully" >> "$LOGDIR/website-check.log"
else
    echo "[$TIMESTAMP] Failed to send: $OUTPUT" >> "$LOGDIR/website-check.log"
fi
