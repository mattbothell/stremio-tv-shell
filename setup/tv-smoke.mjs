// Stremio TV smoke test: talks to the installed app over the WebView2 debugging port and checks
// that the TV web UI loads, reaches the streaming server, and plays a video.
const PORT = 9222;
const VIDEO = 'https://test-videos.co.uk/vids/bigbuckbunny/mp4/h264/360/Big_Buck_Bunny_360_10s_1MB.mp4';
const sleep = (ms) => new Promise((resolve) => setTimeout(resolve, ms));

let page;
for (let i = 0; i < 60 && !page; i++) {
    try {
        const targets = await (await fetch(`http://127.0.0.1:${PORT}/json`)).json();
        page = targets.find((t) => t.type === 'page' && t.url.includes('stremio-tv-web'));
    } catch { /* not up yet */ }
    if (!page) await sleep(1000);
}
if (!page) throw new Error('The app never opened the TV web UI');

const socket = new WebSocket(page.webSocketDebuggerUrl);
await new Promise((resolve, reject) => { socket.onopen = resolve; socket.onerror = reject; });
let id = 0;
const waiting = new Map();
socket.onmessage = ({ data }) => {
    const message = JSON.parse(data);
    waiting.get(message.id)?.(message);
    waiting.delete(message.id);
};
const send = (method, params = {}) => new Promise((resolve) => {
    waiting.set(++id, resolve);
    socket.send(JSON.stringify({ id, method, params }));
});
const evaluate = async (expression) => {
    const { result } = await send('Runtime.evaluate', { expression: `(async () => { ${expression} })()`, awaitPromise: true, returnByValue: true });
    if (result.exceptionDetails) throw new Error(JSON.stringify(result.exceptionDetails.exception));
    return result.result.value;
};

const failures = [];
const check = (name, ok, detail) => {
    console.log(`${ok ? 'PASS' : 'FAIL'}  ${name}  ${JSON.stringify(detail)}`);
    if (!ok) failures.push(name);
};

// Record what the native player reports.
await evaluate(`window.__events = []; window.chrome.webview.addEventListener('message', (e) => {
    try { const m = JSON.parse(e.data); if (Array.isArray(m.args)) window.__events.push(m.args); } catch {}
});`);
await sleep(8000);

const ui = await evaluate('return { cls: document.documentElement.className, posters: document.querySelectorAll("a[href*=detail]").length }');
check('TV mode on', ui.cls.includes('tv-mode'), ui.cls);
check('catalog loaded', ui.posters > 0, ui.posters);
const server = await evaluate(`
    const state = await navigator.permissions.query({ name: 'local-network-access' }).then((p) => p.state, () => 'n/a');
    const status = await fetch('http://127.0.0.1:11470/settings', { signal: AbortSignal.timeout(15000) }).then((r) => r.status, String);
    return { state, status }`);
check('streaming server reachable', server.status === 200, server);
const size = await evaluate('return [innerWidth * devicePixelRatio, innerHeight * devicePixelRatio, screen.width * devicePixelRatio, screen.height * devicePixelRatio].map(Math.round)');
check('fills the screen', Math.abs(size[0] - size[2]) <= 2 && Math.abs(size[1] - size[3]) <= 2, size);

await evaluate(`
    location.hash = '#/search';
    await new Promise((r) => setTimeout(r, 2000));
    const input = document.querySelector('input');
    input.focus();
    const data = new DataTransfer();
    data.setData('text', '${VIDEO}');
    input.dispatchEvent(new ClipboardEvent('paste', { clipboardData: data, bubbles: true, cancelable: true }));`);
await sleep(9000);
const player = await evaluate(`
    const times = window.__events.filter((a) => a[0] === 'mpv-prop-change' && a[1]?.name === 'time-pos').map((a) => a[1].data).filter((t) => typeof t === 'number');
    return { route: location.hash.slice(0, 9), maxTime: Math.max(0, ...times), events: [...new Set(window.__events.map((a) => a[0] + ':' + (a[1]?.name ?? '')))].slice(0, 30) }`);
check('video plays', player.route === '#/player/' && player.maxTime > 1, player);

socket.close();
if (failures.length) { console.error(`Failed: ${failures.join(', ')}`); process.exit(1); }
