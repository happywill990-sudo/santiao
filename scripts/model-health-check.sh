#!/bin/bash
# 模型健康检测与自动切换脚本
# 每4小时运行一次，检测当前模型是否可用，若不可用则切换备用模型

OPENCLAW_CONFIG="/home/w/.openclaw/openclaw.json"
LOG_FILE="/home/w/.openclaw/workspace/logs/model-switch.log"

# 备用模型列表（按优先级排序，从配置的 models 里选）
BACKUP_MODELS=("gpt-4o" "claude-opus-4-6-20260205" "MiniMax-M2.5" "qwen3.5-plus")

# 日志函数
log() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1" | tee -a "$LOG_FILE"
}

# 读取当前模型配置
get_current_model() {
    jq -r '.agents.defaults.model.primary // .defaultModel.primary' "$OPENCLAW_CONFIG" 2>/dev/null
}

# 根据模型名获取 provider
get_provider_for_model() {
    local model="$1"
    
    # 遍历所有 provider，找哪个包含这个模型
    for provider in $(jq -r '.models.providers | keys[]' "$OPENCLAW_CONFIG" 2>/dev/null); do
        if jq -r ".models.providers.$provider.models[].id" "$OPENCLAW_CONFIG" 2>/dev/null | grep -q "^${model}$"; then
            echo "$provider"
            return 0
        fi
    done
    
    # 默认返回 custom
    echo "custom"
}

# 测试模型是否可用
test_model() {
    local model="$1"
    
    provider=$(get_provider_for_model "$model")
    
    # 读取 provider 配置
    base_url=$(jq -r ".models.providers.$provider.baseUrl" "$OPENCLAW_CONFIG" 2>/dev/null)
    api_key=$(jq -r ".models.providers.$provider.apiKey" "$OPENCLAW_CONFIG" 2>/dev/null)
    api_type=$(jq -r ".models.providers.$provider.api" "$OPENCLAW_CONFIG" 2>/dev/null)
    
    if [ "$base_url" = "null" ] || [ -z "$base_url" ]; then
        log "模型 $model: 无法获取 provider $provider 配置"
        return 1
    fi
    
    log "测试模型: $model, Provider: $provider, URL: $base_url"
    
    # 根据 API 类型构造请求
    if [ "$api_type" = "anthropic-messages" ]; then
        # Anthropic API - 注意 doce 的 baseUrl 已经是完整路径
        response=$(curl -s -w "\n%{http_code}" -X POST "$base_url/v1/messages" \
            -H "Content-Type: application/json" \
            -H "x-api-key: $api_key" \
            -H "anthropic-version: 2023-06-01" \
            -d "{\"model\": \"$model\", \"max_tokens\": 10, \"messages\": [{\"role\": \"user\", \"content\": \"hi\"}]}" 2>/dev/null)
    else
        # OpenAI 兼容 API
        response=$(curl -s -w "\n%{http_code}" -X POST "$base_url/chat/completions" \
            -H "Content-Type: application/json" \
            -H "Authorization: Bearer $api_key" \
            -d "{\"model\": \"$model\", \"messages\": [{\"role\": \"user\", \"content\": \"hi\"}], \"max_tokens\": 5}" 2>/dev/null)
    fi
    
    http_code=$(echo "$response" | tail -n1)
    body=$(echo "$response" | sed '$d')
    
    if [ "$http_code" = "200" ]; then
        if echo "$body" | grep -q '"choices"\|"content"'; then
            log "模型 $model 测试成功 (HTTP $http_code)"
            return 0
        fi
    fi
    
    # 检查是否是"无渠道"错误
    if echo "$body" | grep -q "No available account\|无可用渠道\|no available"; then
        log "模型 $model 暂时不可用 (HTTP $http_code, 渠道问题): ${body:0:80}"
        return 2
    fi
    
    # 检查是否是模型不存在
    if echo "$body" | grep -q "model_not_found\|模型不存在\|model_not_found"; then
        log "模型 $model 不存在，跳过"
        return 3
    fi
    
    log "模型 $model 测试失败 (HTTP $http_code): ${body:0:100}"
    return 1
}

# 切换模型
switch_model() {
    local new_model="$1"
    
    # 备份当前配置
    cp "$OPENCLAW_CONFIG" "${OPENCLAW_CONFIG}.backup.$(date +%Y%m%d%H%M%S)"
    
    # 使用 jq 替换模型配置
    jq ".agents.defaults.model.primary = \"$new_model\"" "$OPENCLAW_CONFIG" > "${OPENCLAW_CONFIG}.tmp" && \
        mv "${OPENCLAW_CONFIG}.tmp" "$OPENCLAW_CONFIG"
    
    log "模型已切换: $new_model"
    
    # 同时更新 TOOLS.md 保持一致
    sed -i "s/^- \*\*Model:\*\* .*/- **Model:** $new_model/" /home/w/.openclaw/workspace/TOOLS.md 2>/dev/null || true
    
    # 通知用户
    /home/w/.npm-global/bin/openclaw message send -t "模型切换通知" -m "当前模型不可用，已自动切换到: $new_model" 2>/dev/null || true
}

# 主逻辑
main() {
    mkdir -p "$(dirname "$LOG_FILE")"
    
    current_model=$(get_current_model)
    log "========== 开始检测模型: $current_model =========="
    
    # 测试当前模型
    test_result=0
    test_model "$current_model"
    test_result=$?
    
    if [ $test_result -eq 0 ]; then
        log "当前模型 $current_model 正常工作"
    elif [ $test_result -eq 2 ]; then
        log "当前模型 $current_model 暂时不可用(渠道问题)，等待下次重试"
    elif [ $test_result -eq 3 ]; then
        log "当前模型 $current_model 不存在，开始切换..."
        for backup in "${BACKUP_MODELS[@]}"; do
            if [ "$backup" = "$current_model" ]; then
                continue
            fi
            log "尝试备用模型: $backup"
            if test_model "$backup"; then
                switch_model "$backup"
                break
            fi
        done
    else
        log "当前模型 $current_model 不可用，开始切换..."
        for backup in "${BACKUP_MODELS[@]}"; do
            if [ "$backup" = "$current_model" ]; then
                continue
            fi
            log "尝试备用模型: $backup"
            if test_model "$backup"; then
                switch_model "$backup"
                break
            fi
        done
    fi
    
    log "========== 检测完成 =========="
}

main
