// Drives headless Chrome over the DevTools protocol (Node's built-in WebSocket, no packages) to capture the
// game canvas after a list of key presses. Usage: node tools/shoot.mjs URL OUT.png key,key,...
// A key is a KeyboardEvent code ("Enter", "KeyS", "Digit2", "ArrowDown") or "wait" (one beat, 700 ms).
import { spawn } from "node:child_process";
import { writeFileSync, mkdtempSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";

const [url, out, keyList = ""] = process.argv.slice(2);
const PORT = 9300 + Math.floor(Math.random() * 500);
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
const chrome = spawn("google-chrome", ["--headless=new", "--no-sandbox", "--disable-gpu", "--hide-scrollbars",
	`--remote-debugging-port=${PORT}`, `--user-data-dir=${mkdtempSync(join(tmpdir(), "yacht-shot-"))}`,
	"--window-size=640,700", "about:blank"], { stdio: "ignore" });

try {
	let target = null;
	for (let i = 0; i < 50 && !target; i++) {
		await sleep(200);
		try { target = (await (await fetch(`http://127.0.0.1:${PORT}/json/list`)).json()).find((t) => t.type === "page"); } catch (e) { /* not up yet */ }
	}
	if (!target) { throw new Error("chrome did not start"); }
	const ws = new WebSocket(target.webSocketDebuggerUrl);
	await new Promise((r) => ws.addEventListener("open", r, { once: true }));
	let id = 0;
	const waiting = new Map();
	ws.addEventListener("message", (e) => {
		const msg = JSON.parse(e.data);
		if (msg.id && waiting.has(msg.id)) { waiting.get(msg.id)(msg); waiting.delete(msg.id); }
	});
	const send = (method, params = {}) => new Promise((r) => { id += 1; waiting.set(id, r); ws.send(JSON.stringify({ id, method, params })); });
	const evaluate = async (expression) => (await send("Runtime.evaluate", { expression, returnByValue: true })).result?.result?.value;

	await send("Emulation.setDeviceMetricsOverride", { width: 640, height: 700, deviceScaleFactor: 1, mobile: false });
	await send("Page.enable");
	await send("Page.navigate", { url });
	for (let i = 0; i < 50 && !(await evaluate("document.readyState === 'complete'")); i++) { await sleep(100); }
	await sleep(1500);
	for (const code of keyList.split(",").filter(Boolean)) {
		if (code !== "wait") {
			const key = code.startsWith("Key") ? code.slice(3).toLowerCase() : code.startsWith("Digit") ? code.slice(5) : code;
			await evaluate(`window.dispatchEvent(new KeyboardEvent("keydown", { key: ${JSON.stringify(key)}, code: ${JSON.stringify(code)} }))`);
		}
		await sleep(700);
	}
	const rect = await evaluate("(() => { const r = document.getElementById('screen').getBoundingClientRect(); return { x: r.left, y: r.top, width: r.width, height: r.height }; })()");
	const shot = await send("Page.captureScreenshot", { format: "png", clip: { ...rect, scale: 1 } });
	writeFileSync(out, Buffer.from(shot.result.data, "base64"));
	console.log(`${out} (${rect.width}x${rect.height})`);
	ws.close();
} finally {
	chrome.kill();
}
