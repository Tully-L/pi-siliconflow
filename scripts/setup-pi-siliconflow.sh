#!/usr/bin/env bash
# ============================================================
# pi + 硅基流动 一键配置脚本
# 自动生成 models.json / auth.json / models-store.json，
# 并在 ~/.zshrc 追加 PI_OFFLINE=1。
#
# 用法:
#   bash setup-pi-siliconflow.sh <你的硅基卡密>
#   例: bash setup-pi-siliconflow.sh sk-xxxxxxxx
#
# 说明:
#   - 会自动备份 ~/.pi/agent 下原有文件到 backup-时间戳/
#   - 只改配置，不碰其他任何东西
#   - 改完请重开 pi 窗口生效
# ============================================================
set -euo pipefail

# ---------- 参数 ----------
if [ $# -lt 1 ]; then
  echo "用法: bash $0 <硅基卡密>"
  echo "例:   bash $0 sk-xxxx"
  exit 1
fi
API_KEY="$1"
AGENT_DIR="$HOME/.pi/agent"

# ---------- 校验卡密格式 ----------
if [[ ! "$API_KEY" =~ ^sk-[A-Za-z0-9_-]+$ ]]; then
  echo "❌ 卡密格式不对，应该以 sk- 开头（如 sk-xxxx）"
  exit 1
fi

# ---------- 检查 pi 是否安装 ----------
if ! command -v pi >/dev/null 2>&1; then
  echo "⚠️  没检测到 pi 命令。请先安装 pi：npm i -g @earendil-works/pi-coding-agent"
  exit 1
fi

# ---------- 备份 ----------
BACKUP="$AGENT_DIR/backup-$(date +%Y%m%d-%H%M%S)"
mkdir -p "$BACKUP"
for f in models.json models-store.json auth.json settings.json; do
  [ -f "$AGENT_DIR/$f" ] && cp "$AGENT_DIR/$f" "$BACKUP/" 2>/dev/null || true
done
echo "📦 已备份原配置到: $BACKUP"

# ---------- models.json ----------
cat > "$AGENT_DIR/models.json" <<'JSONEOF'
{
  "providers": {
    "deepseek": {
      "baseUrl": "https://api.siliconflow.cn/v1",
      "api": "openai-completions",
      "apiKey": "PLACEHOLDER_API_KEY",
      "models": [
        {
          "id": "deepseek-ai/DeepSeek-V4-Flash",
          "name": "DeepSeek V4 Flash (SiliconFlow)",
          "contextWindow": 1000000,
          "maxTokens": 384000,
          "reasoning": true,
          "cost": { "input": 0.14, "output": 0.28, "cacheRead": 0.0028, "cacheWrite": 0.14 },
          "compat": {
            "requiresReasoningContentOnAssistantMessages": true,
            "thinkingFormat": "deepseek",
            "reasoningEffortMap": { "minimal": "high", "low": "high", "medium": "high", "high": "high", "xhigh": "max" }
          }
        },
        {
          "id": "deepseek-ai/DeepSeek-V4-Pro",
          "name": "DeepSeek V4 Pro (SiliconFlow)",
          "contextWindow": 1000000,
          "maxTokens": 384000,
          "reasoning": true,
          "cost": { "input": 0.435, "output": 0.87, "cacheRead": 0.003625, "cacheWrite": 0.435 },
          "compat": {
            "requiresReasoningContentOnAssistantMessages": true,
            "thinkingFormat": "deepseek",
            "reasoningEffortMap": { "minimal": "high", "low": "high", "medium": "high", "high": "high", "xhigh": "max" }
          }
        }
      ]
    }
  }
}
JSONEOF
# 替换占位符为真实卡密
sed -i '' "s/PLACEHOLDER_API_KEY/$API_KEY/" "$AGENT_DIR/models.json"
echo "✅ models.json 已生成"

# ---------- auth.json ----------
cat > "$AGENT_DIR/auth.json" <<JSONEOF
{
  "deepseek": {
    "type": "api_key",
    "key": "$API_KEY"
  }
}
JSONEOF
echo "✅ auth.json 已生成"

# ---------- models-store.json (锁定, 防被 pi.dev 覆盖) ----------
cat > "$AGENT_DIR/models-store.json" <<'JSONEOF'
{
  "deepseek": {
    "models": [
      {
        "id": "deepseek-ai/DeepSeek-V4-Flash",
        "name": "DeepSeek V4 Flash (SiliconFlow)",
        "api": "openai-completions",
        "baseUrl": "https://api.siliconflow.cn/v1",
        "provider": "deepseek",
        "reasoning": true,
        "input": ["text"],
        "cost": { "input": 0.14, "output": 0.28, "cacheRead": 0.0028, "cacheWrite": 0.14 },
        "contextWindow": 1000000,
        "maxTokens": 384000,
        "compat": {
          "supportsStore": false,
          "supportsDeveloperRole": false,
          "requiresReasoningContentOnAssistantMessages": true,
          "thinkingFormat": "deepseek"
        },
        "thinkingLevelMap": { "minimal": "high", "low": "high", "medium": "high", "high": "high", "max": "max" }
      },
      {
        "id": "deepseek-ai/DeepSeek-V4-Pro",
        "name": "DeepSeek V4 Pro (SiliconFlow)",
        "api": "openai-completions",
        "baseUrl": "https://api.siliconflow.cn/v1",
        "provider": "deepseek",
        "reasoning": true,
        "input": ["text"],
        "cost": { "input": 0.435, "output": 0.87, "cacheRead": 0.003625, "cacheWrite": 0.435 },
        "contextWindow": 1000000,
        "maxTokens": 384000,
        "compat": {
          "supportsStore": false,
          "supportsDeveloperRole": false,
          "requiresReasoningContentOnAssistantMessages": true,
          "thinkingFormat": "deepseek"
        },
        "thinkingLevelMap": { "minimal": "high", "low": "high", "medium": "high", "high": "high", "max": "max" }
      }
    ],
    "checkedAt": 9999999999999,
    "lastModified": 9999999999999,
    "etag": "local-siliconflow-pinned"
  }
}
JSONEOF
echo "✅ models-store.json 已生成(已锁定, 防覆盖)"

# ---------- settings.json (默认模型) ----------
cat > "$AGENT_DIR/settings.json" <<'JSONEOF'
{
  "defaultProvider": "deepseek",
  "defaultModel": "deepseek-ai/DeepSeek-V4-Flash"
}
JSONEOF
echo "✅ settings.json 已生成(默认模型已指向硅基)"

# ---------- ~/.zshrc 追加 PI_OFFLINE ----------
if ! grep -q "PI_OFFLINE" "$HOME/.zshrc" 2>/dev/null; then
  cat >> "$HOME/.zshrc" <<'ZSHEOF'

# pi + 硅基流动: 禁用远程模型目录刷新, 防止配置被覆盖 (setup-pi-siliconflow.sh 添加)
export PI_OFFLINE=1
ZSHEOF
  echo "✅ ~/.zshrc 已追加 PI_OFFLINE=1"
else
  echo "✅ ~/.zshrc 已有 PI_OFFLINE, 跳过"
fi

# ---------- 验证 ----------
echo ""
echo "===== 验证 ====="
python3 -c "
import json
d = json.load(open('$AGENT_DIR/models.json'))
print('models.json baseUrl:', d['providers']['deepseek']['baseUrl'])
print('models.json apiKey :', d['providers']['deepseek']['apiKey'][:8] + '...')
" 2>/dev/null || echo "⚠️  python3 不可用, 跳过验证"

echo ""
echo "🎉 配置完成！"
echo ""
echo "接下来:"
echo "  1. 重开 pi 窗口 (配置只对新窗口生效)"
echo "  2. 验证: 在 pi 里发一条消息, 正常回复即走硅基"
echo "  3. 想要界面显示余额? 把 siliconflow-balance.ts 放到 ~/.pi/agent/extensions/"
echo ""
echo "一键验证走没走硅基:"
echo "  curl -s https://api.siliconflow.cn/v1/chat/completions \\"
echo "    -H \"Authorization: Bearer $API_KEY\" -H \"Content-Type: application/json\" \\"
echo "    -d '{\"model\":\"deepseek-ai/DeepSeek-V4-Flash\",\"messages\":[{\"role\":\"user\",\"content\":\"你好\"}]}'"
