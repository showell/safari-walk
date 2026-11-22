// Loaded before rocco.js by scripts/capture_frames.shale with probe=report.
// It saves the frame the moment the loading screen goes (shown.png), keeps
// the page's console reports (game/web/index.html writes one every 20 s of
// walking), then checks that Space freezes the picture: it pauses,
// saves two frames three seconds apart with how much the picture changed
// between them (0 when nothing moves), and walks on. It posts the first
// report, the pause check and both frames, then done.json.
(function () {
	var reports = [];
	var original = console.log;
	console.log = function () {
		var text = Array.from(arguments).map(String).join(" ");
		if (text.indexOf("Safari Walk frame report") === 0) reports.push(text);
		original.apply(console, arguments);
	};
	function wait(ms) { return new Promise(function (done) { setTimeout(done, ms); }); }
	function post(name, body) { return fetch("/capture/" + name, { method: "POST", body: JSON.stringify(body) }); }
	function press(code, key) {
		var init = { code: code, key: key, bubbles: true, cancelable: true };
		window.dispatchEvent(new KeyboardEvent("keydown", init));
		setTimeout(function () { window.dispatchEvent(new KeyboardEvent("keyup", init)); }, 120);
	}
	var small = document.createElement("canvas");
	small.width = 160;
	small.height = 100;
	var context = small.getContext("2d", { willReadFrequently: true });
	function grab() {
		return new Promise(function (done) {
			requestAnimationFrame(function () {
				var canvas = document.getElementById("canvas");
				context.drawImage(canvas, 0, 0, 160, 100);
				done({ png: canvas.toDataURL("image/png"), pixels: context.getImageData(0, 0, 160, 100).data, size: canvas.width + "x" + canvas.height });
			});
		});
	}
	function change(a, b) {
		var all = 0;
		for (var i = 0; i < a.length; i += 4) all += (Math.abs(a[i] - b[i]) + Math.abs(a[i + 1] - b[i + 1]) + Math.abs(a[i + 2] - b[i + 2])) / 3;
		return +(all / (a.length / 4)).toFixed(3);
	}
	async function run() {
		var start = performance.now();
		while (reports.length === 0 && performance.now() - start < 150000) await wait(1000);
		await post("report", { report: reports[0] || "no report in 150 s" });
		press("Digit4", "4");
		await wait(4000);
		press("Space", " ");
		await wait(3000);
		var a = await grab();
		await wait(3000);
		var b = await grab();
		await post("paused-a", { png: a.png });
		await post("paused-b", { png: b.png });
		press("Space", " ");
		await wait(3000);
		var c = await grab();
		await post("walking-on", { png: c.png });
		await post("done", { canvas: a.size, paused_change: change(a.pixels, b.pixels), walking_change: change(b.pixels, c.pixels), lines: [] });
	}
	window.addEventListener("rocco:ready", run);
	// The frame the moment the loading screen goes: the walk's start, if the
	// page held it there.
	window.addEventListener("walk:shown", async function () {
		var shot = await grab();
		await post("shown", { png: shot.png });
	});
})();
