/**
 * SiliconFlow Balance Monitor (硅基流动额度监控)
 *
 * 显示在 pi 输入框上方 (Widget) 的额度监控条:
 *   [硅基流动] ▶ 代金券 ¥15.21 │ 卡密 可用 │ 今日 ¥0.79 [仅供参考]
 *   [DeepSeek 官方] ▶ 官方余额 在用 │ ⚠ 没走硅基! [仅供参考]
 *
 * 原理:
 *  - message_end 事件里累计 assistant 消息的 usage (token 数)
 *  - 按单价(元/百万token)折算人民币消耗 → 代金券剩余 = 初始金额 - 消耗
 *  - 根据当前模型 ID 判断走硅基还是 DeepSeek 官方
 *  - 所有数值均为本地估算, 标注"仅供参考"
 *
 * 配置项在文件顶部 CONFIG 常量, 修改后 /reload 生效。
 */

import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";

// ===== 配置 =====
const CONFIG = {
	// 代金券初始金额(元) — 硅基流动认证奖励券
	voucherInitial: 16.0,
	// 单价(元/百万token)
	// DeepSeek-V4-Flash: 输入0.14输出0.28美元/百万 → 约 1.0 / 2.0 元 (汇率≈7.2)
	priceInput: 1.0,
	priceOutput: 2.0,
	priceCacheRead: 0.02, // 缓存读约 0.0028 美元/百万 → ~0.02 元
	// 识别硅基流动的模型 ID
	siliconModelPrefix: "deepseek-ai/",
	deepseekOfficialModels: new Set(["deepseek-v4-flash", "deepseek-v4-pro"]),
	// 持久化文件(跨重启保留累计消耗)
	stateFile: "",
};

interface UsageTotals {
	input: number;
	output: number;
	cacheRead: number;
	cacheWrite: number;
}

interface State {
	totals: UsageTotals;
	today: UsageTotals;
	todayKey: string;
	lastModelId: string;
	lastProvider: string;
}

function emptyTotals(): UsageTotals {
	return { input: 0, output: 0, cacheRead: 0, cacheWrite: 0 };
}

function defaultState(): State {
	return {
		totals: emptyTotals(),
		today: emptyTotals(),
		todayKey: new Date().toDateString(),
		lastModelId: "",
		lastProvider: "",
	};
}

export default function (pi: ExtensionAPI) {
	const state: State = defaultState();

	// 状态文件路径(懒初始化, 用 os.homedir 避免依赖环境变量)
	CONFIG.stateFile = (() => {
		try {
			const { homedir } = require("node:os");
			return `${homedir()}/.pi/agent/siliconflow-balance-state.json`;
		} catch {
			return "";
		}
	})();

	function loadState(): void {
		if (!CONFIG.stateFile) return;
		try {
			const { readFileSync } = require("node:fs");
			const raw = readFileSync(CONFIG.stateFile, "utf8");
			const d = JSON.parse(raw);
			state.totals = { ...emptyTotals(), ...d.totals };
			state.today = { ...emptyTotals(), ...d.today };
			state.todayKey = d.todayKey ?? new Date().toDateString();
			state.lastModelId = d.lastModelId ?? "";
			state.lastProvider = d.lastProvider ?? "";
		} catch {
			// 首次运行或文件损坏, 用默认值
		}
	}

	function saveState(): void {
		if (!CONFIG.stateFile) return;
		try {
			const { writeFileSync, mkdirSync } = require("node:fs");
			const { dirname } = require("node:path");
			mkdirSync(dirname(CONFIG.stateFile), { recursive: true });
			writeFileSync(CONFIG.stateFile, JSON.stringify(state, null, 2), "utf8");
		} catch {
			// 忽略写入失败
		}
	}

	// 累计消耗 → 人民币
	function calcCostYuan(u: UsageTotals): number {
		return (
			(u.input * CONFIG.priceInput +
				u.output * CONFIG.priceOutput +
				(u.cacheRead + u.cacheWrite) * CONFIG.priceCacheRead) /
			1_000_000
		);
	}

	// 判断当前走哪家
	function detectProvider(modelId: string): "silicon" | "deepseek" {
		if (!modelId) return "silicon";
		if (modelId.startsWith(CONFIG.siliconModelPrefix)) return "silicon";
		if (CONFIG.deepseekOfficialModels.has(modelId)) return "deepseek";
		return "silicon";
	}

	// 渲染 widget (返回一行或多行)
	function renderWidget(theme: any): string[] {
		const provider = detectProvider(state.lastModelId);
		const isSilicon = provider === "silicon";
		const totalYuan = calcCostYuan(state.totals);
		const todayYuan = calcCostYuan(state.today);
		const voucherLeft = CONFIG.voucherInitial - totalYuan;

		const parts: string[] = [];

		if (isSilicon) {
			parts.push(theme.fg("success", "[硅基流动]"));
			if (voucherLeft > 0) {
				parts.push(
					theme.fg("accent", "▶ 代金券") +
						" " +
						theme.fg("success", `¥${voucherLeft.toFixed(2)}`)
				);
				parts.push(
					theme.fg("dim", "│") +
						" " +
						theme.fg("muted", "卡密") +
						" " +
						theme.fg("success", "可用")
				);
			} else {
				parts.push(theme.fg("warning", "▶ 卡密 在用"));
				parts.push(
					theme.fg("muted", "代金券") +
						" " +
						theme.fg("warning", "已用完")
				);
			}
			parts.push(
				theme.fg("dim", "│") +
					" " +
					theme.fg("muted", "今日") +
					" " +
					theme.fg("warning", `¥${todayYuan.toFixed(2)}`)
			);
		} else {
			parts.push(theme.fg("warning", "[DeepSeek 官方]"));
			parts.push(theme.fg("warning", "▶ 官方余额 在用"));
			parts.push(theme.fg("dim", "│") + " " + theme.fg("error", "⚠ 没走硅基!"));
		}

		parts.push(theme.fg("muted", "[仅供参考]"));

		return [parts.join(" ")];
	}

	function refresh(ctx: any): void {
		if (!ctx || !ctx.hasUI) return;
		try {
			ctx.ui.setWidget("silicon-balance", renderWidget(ctx.ui.theme));
		} catch (e: any) {
			// 出错时显示错误, 便于排查(不再静默吞掉)
			try {
				ctx.ui.setWidget("silicon-balance", [
					`[硅基监控错误] ${e?.message ?? e}`,
				]);
			} catch {}
		}
	}

	// --- 事件 ---

	pi.on("session_start", async (_event, ctx) => {
		loadState();
		state.lastModelId = ctx.model?.id ?? "";
		state.lastProvider = ctx.model?.provider ?? "";
		refresh(ctx);
	});

	pi.on("model_select", async (_event, ctx) => {
		state.lastModelId = ctx.model?.id ?? "";
		state.lastProvider = ctx.model?.provider ?? "";
		saveState();
		refresh(ctx);
	});

	pi.on("message_end", async (event, ctx) => {
		const msg = event.message;
		if (msg.role !== "assistant") return;
		const usage = msg.usage;
		if (!usage) return;

		state.totals.input += usage.input ?? 0;
		state.totals.output += usage.output ?? 0;
		state.totals.cacheRead += usage.cacheRead ?? 0;
		state.totals.cacheWrite += usage.cacheWrite ?? 0;

		// 每日滚动
		const now = new Date().toDateString();
		if (now !== state.todayKey) {
			state.todayKey = now;
			state.today = emptyTotals();
		}
		state.today.input += usage.input ?? 0;
		state.today.output += usage.output ?? 0;
		state.today.cacheRead += usage.cacheRead ?? 0;
		state.today.cacheWrite += usage.cacheWrite ?? 0;

		// 记录模型(消息里可能带)
		if (msg.model) {
			state.lastModelId = msg.model;
		}

		saveState();
		refresh(ctx);
	});

	// 会话切换时刷新
	pi.on("session_info_changed", async (_event, ctx) => {
		refresh(ctx);
	});
}
