# pi + 硅基流动 一键配置包

> 配套公众号文章《DeepSeek 已经很便宜，但换到硅基流动又省了一截》的使用说明。
> 仓库：https://github.com/Tully-L/tully-claude-skills

## 你需要准备的

1. 一个**硅基流动**账号（siliconflow.cn）
2. 一张**卡密**（闲鱼买的 或 控制台生成的 API Key，形如 `sk-xxxx`）
3. 本机已安装 **pi**（`npm i -g @earendil-works/pi-coding-agent`）

> 有免费代金券的话不用管，消费时自动优先抵扣。

## 方式一：一键配置（推荐）

把整个仓库下载下来（或只下载脚本），然后运行：

```bash
# 下载仓库
git clone https://github.com/Tully-L/tully-claude-skills.git
cd tully-claude-skills

# 一键配置（填入你的卡密）
bash scripts/setup-pi-siliconflow.sh sk-你的卡密
```

脚本会自动：
- ✅ 生成 `~/.pi/agent/models.json`（指向硅基流动）
- ✅ 生成 `~/.pi/agent/auth.json`（写入卡密）
- ✅ 生成 `~/.pi/agent/models-store.json`（锁定，防被 pi.dev 覆盖回 DeepSeek）
- ✅ 设置默认模型
- ✅ 在 `~/.zshrc` 追加 `PI_OFFLINE=1`
- ✅ 自动备份你原来的配置到 `backup-时间戳/`

**然后重开 pi 窗口即可生效。**

## 方式二：手动配置

如果不想跑脚本，手动改 4 个文件（都在 `~/.pi/agent/` 下），内容见下。

### 1. models.json

```json
{
  "providers": {
    "deepseek": {
      "baseUrl": "https://api.siliconflow.cn/v1",
      "apiKey": "sk-你的卡密",
      "models": [
        {
          "id": "deepseek-ai/DeepSeek-V4-Flash",
          "name": "DeepSeek V4 Flash (SiliconFlow)",
          "reasoning": true,
          "contextWindow": 1000000,
          "maxTokens": 384000,
          "compat": { "thinkingFormat": "deepseek" }
        }
      ]
    }
  }
}
```

### 2. auth.json

```json
{
  "deepseek": {
    "type": "api_key",
    "key": "sk-你的卡密"
  }
}
```

### 3. models-store.json（防覆盖，关键）

```json
{
  "deepseek": {
    "models": [
      {
        "id": "deepseek-ai/DeepSeek-V4-Flash",
        "api": "openai-completions",
        "baseUrl": "https://api.siliconflow.cn/v1",
        "provider": "deepseek",
        "reasoning": true,
        "contextWindow": 1000000,
        "maxTokens": 384000,
        "compat": { "thinkingFormat": "deepseek" }
      }
    ],
    "checkedAt": 9999999999999,
    "lastModified": 9999999999999,
    "etag": "local-siliconflow-pinned"
  }
}
```

### 4. ~/.zshrc 追加

```bash
export PI_OFFLINE=1
```

## 安装扩展：界面实时显示余额

把 `extensions/siliconflow-balance.ts` 复制到 `~/.pi/agent/extensions/`（没有就创建），重开 pi 即可看到：

```
[硅基流动] ▶ 代金券 ¥15.81 │ 卡密 可用 │ 今日 ¥0.19 [仅供参考]
```

## 验证是否走硅基

```bash
curl -s https://api.siliconflow.cn/v1/chat/completions \
  -H "Authorization: Bearer sk-你的卡密" -H "Content-Type: application/json" \
  -d '{"model":"deepseek-ai/DeepSeek-V4-Flash","messages":[{"role":"user","content":"你好"}]}'
```

## 常见问题

| 问题 | 解决 |
|---|---|
| 报 `Model does not exist` | 模型 ID 用 `deepseek-ai/DeepSeek-V4-Flash`，不是 `deepseek-v4-flash` |
| 配置后还是走 DeepSeek 官方 | 重开窗口；确认 apiKey 是字面量不是环境变量；确认 PI_OFFLINE=1 |
| 扩展装了没显示 | 确认文件在 `~/.pi/agent/extensions/`，且重开了窗口 |

---

有问题在公众号文章评论区留言，或提 GitHub Issue。
