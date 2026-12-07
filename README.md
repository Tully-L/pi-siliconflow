# pi + 硅基流动（SiliconFlow）省钱方案

给在终端用 pi 编程、想通过硅基流动调用 DeepSeek 的用户。配置脚本把 pi 的默认模型指向硅基流动的 DeepSeek V4 Flash，同时注册 V4 Pro。可选扩展在输入框上方显示代金券剩余和当天用量的本地估算，方便你边用边看。实际扣费以硅基流动账单为准。 [pi 项目](https://github.com/earendil-works/pi)

配套公众号文章：《DeepSeek 已经很便宜，但换到硅基流动又省了一截》

## 效果

![pi 实际运行界面，输入框上方是硅基流动额度条，右下角是当前 Flash 模型](assets/effect-widget.png)

这是项目已有运行截图的局部。图中的 `¥15.78` 是扩展根据初始券额和累计 token 估算的剩余额度，`今日 ¥0.22` 是当日估算用量。扩展按模型 ID 判断渠道，按代码里的单价估算，不会查询账户账单或验证密钥。可按自己的情况修改 `extensions/siliconflow-balance.ts` 顶部 `CONFIG` 的券额和单价。

## 快速开始

### 1. 准备

- 在硅基流动控制台取得自己的 API Key（`sk-` 开头）。[硅基流动](https://siliconflow.cn)
- 一键脚本使用 Bash、macOS/BSD 的 `sed -i ''` 并修改 `~/.zshrc`。本文在 macOS、zsh、pi 0.83.0 上验证；GNU/Linux 用户可参考[手动配置](docs/USAGE.md)。
- pi 0.83.0 要求 Node.js 22.19.0 或以上版本。用 `npm install -g @earendil-works/pi-coding-agent@0.83.0` 安装与本文一致的版本，运行 `pi --version` 检查。脚本最后还会尝试使用 Python 3 检查生成的 JSON。

### 2. 一键配置

在 zsh 或 Bash 中逐行执行。运行 `read -rs SILICONFLOW_KEY` 时粘贴自己的密钥并按回车，输入不会显示在终端里。

```bash
git clone https://github.com/Tully-L/pi-siliconflow.git
cd pi-siliconflow
read -rs SILICONFLOW_KEY
(umask 077; bash scripts/setup-pi-siliconflow.sh "$SILICONFLOW_KEY" >/dev/null) && printf '配置已写入\n'
unset SILICONFLOW_KEY
```

脚本会在标准输出打印含完整密钥的 curl 示例，所以上面的命令隐藏了其输出。配置文件内含明文密钥，请妥善保管。它会先将已有的四个同名配置备份到 `~/.pi/agent/backup-时间戳/`，然后整体重写它们。若有自定义提供商或其他设置，可从备份中取回或按手动说明合并。

脚本自动完成：
- 生成 `~/.pi/agent/models.json`（指向硅基流动）
- 生成 `~/.pi/agent/auth.json`（写入卡密）
- 生成 `~/.pi/agent/models-store.json`（锁定，防被覆盖回 DeepSeek）
- 设置默认模型
- 在 `~/.zshrc` 追加 `PI_OFFLINE=1`
- 自动备份原配置

新开一个 zsh 终端，再启动 `pi`，让进程读取新配置和 `PI_OFFLINE=1`。如果用的是别的 shell，需要自行设置该环境变量。

### 3. 安装余额显示扩展（可选）

```bash
mkdir -p ~/.pi/agent/extensions
cp extensions/siliconflow-balance.ts ~/.pi/agent/extensions/
```

重开 pi，输入框上方就会出现额度显示。

### 4. 验证

先做本地检查，无需联网调用模型：

```bash
PI_OFFLINE=1 pi --list-models deepseek-ai/DeepSeek-V4
```

用演示密钥在独立用户目录里实测，列表包含 `deepseek-ai/DeepSeek-V4-Flash` 和 `deepseek-ai/DeepSeek-V4-Pro`。这一步验证 pi 能加载模型配置。要验证自己的密钥和账户能否调用服务，可在 pi 中发一条短消息，或单独运行下面的 API 请求（按账户规则计费）：

```bash
read -rs SILICONFLOW_KEY
curl -sS https://api.siliconflow.cn/v1/chat/completions \
  -H "Authorization: Bearer $SILICONFLOW_KEY" -H "Content-Type: application/json" \
  -d '{"model":"deepseek-ai/DeepSeek-V4-Flash","messages":[{"role":"user","content":"你好"}]}'
unset SILICONFLOW_KEY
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
