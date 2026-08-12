# pi + 硅基流动（SiliconFlow）省钱方案

让 [pi](https://github.com/earendil-works/pi)（本地 AI coding agent）用硅基流动跑 DeepSeek 模型，**同一模型花费更少**，并在界面实时显示额度消耗。

配套公众号文章：《DeepSeek 已经很便宜，但换到硅基流动又省了一截》

## 效果

在 pi 输入框上方实时显示一行额度信息：

```
[硅基流动] ▶ 代金券 ¥15.81 │ 卡密 可用 │ 今日 ¥0.19 [仅供参考]
```

走哪家、在扣哪种额度、还剩多少、今天花了多少，一眼看清。

![pi 界面额度显示](assets/effect-widget.png)

## 快速开始

### 1. 准备

- 一个**硅基流动**账号（[siliconflow.cn](https://siliconflow.cn)）
- 一张**卡密**（闲鱼买的或控制台生成的 API Key，形如 `sk-xxxx`）
- 本机已安装 pi：`npm i -g @earendil-works/pi-coding-agent`

> 有免费代金券的话不用管，消费时自动优先抵扣。

### 2. 一键配置

```bash
git clone https://github.com/Tully-L/pi-siliconflow.git
cd pi-siliconflow
bash scripts/setup-pi-siliconflow.sh sk-你的卡密
```

脚本自动完成：
- 生成 `~/.pi/agent/models.json`（指向硅基流动）
- 生成 `~/.pi/agent/auth.json`（写入卡密）
- 生成 `~/.pi/agent/models-store.json`（锁定，防被覆盖回 DeepSeek）
- 设置默认模型
- 在 `~/.zshrc` 追加 `PI_OFFLINE=1`
- 自动备份原配置

**然后重开 pi 窗口即可生效。**

### 3. 安装余额显示扩展（可选）

```bash
mkdir -p ~/.pi/agent/extensions
cp extensions/siliconflow-balance.ts ~/.pi/agent/extensions/
```

重开 pi，输入框上方就会出现额度显示。

### 4. 验证

```bash
curl -s https://api.siliconflow.cn/v1/chat/completions \
  -H "Authorization: Bearer sk-你的卡密" -H "Content-Type: application/json" \
  -d '{"model":"deepseek-ai/DeepSeek-V4-Flash","messages":[{"role":"user","content":"你好"}]}'
```

## 手动配置

不想跑脚本？见 [docs/USAGE.md](docs/USAGE.md)，包含 4 个配置文件的完整内容。

## 目录结构

```
pi-siliconflow/
├── scripts/
│   └── setup-pi-siliconflow.sh   # 一键配置脚本
├── extensions/
│   └── siliconflow-balance.ts    # 余额显示扩展
└── docs/
    └── USAGE.md                  # 手动配置完整说明
```

## 常见问题

| 问题 | 解决 |
|---|---|
| 报 `Model does not exist` | 模型 ID 用 `deepseek-ai/DeepSeek-V4-Flash`，不是 `deepseek-v4-flash` |
| 配置后还是走 DeepSeek 官方 | 重开窗口；确认 apiKey 是字面量；确认 `PI_OFFLINE=1` |
| 扩展装了没显示 | 确认在 `~/.pi/agent/extensions/`，且重开了窗口 |

## License

MIT
