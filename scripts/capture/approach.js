// Loaded before rocco.js by scripts/capture_frames.shale with probe=approach,
// with a `?start=` in the query as the jeep pulls into the lot (start=366:
// it parks at 370, the cut to the porch is at 380 and the doorway at 399),
// and best with `slow=10&trace=1` (Switches.roc): the walk's clock ten times
// slower, so frames on a slow box fall about 16 cm apart, and the game's own
// place and clock logged each frame. `frames=` in the query is how many
// frames it reads in a row (40 unset), following the walker from the lot
// through the doors.
// In each frame it sums the brightness (the mean of red, green and blue) in a
// grid of four columns by three rows, in the whole frame, and of the neon's
// blue pixels alone (blue past 150 and past red by 60), with how many there
// are. A steady scene changes smoothly as the walker comes on; something that
// blinks jumps. The jump is each frame's second difference, |g(t) - (g(t-1) +
// g(t+1)) / 2|, as a share of the region's mean, as poollamp.js measures the
// pool lamp. With each frame it gives the walk's place and clock as the game
// logged them (`game: at <walked> <seconds>`, with trace=1; else the page's
// reckoning) and whether the sign's misfiring letter was in its 1.6 s
// stutter then (Tavern.letter_on's window), so a jump can be laid beside the
// misfire. It posts every tenth frame and each frame where a region jumps
// past 5 percent with the frames either side, approach.json, then done.
(function () {
	function wait(ms) { return new Promise(function (done) { setTimeout(done, ms); }); }
	function post(name, body) { return fetch("/capture/" + name, { method: "POST", body: JSON.stringify(body) }); }
	var W = 960, H = 600, COLS = 4, ROWS = 3;
	var copy = document.createElement("canvas");
	copy.width = W;
	copy.height = H;
	var context = copy.getContext("2d", { willReadFrequently: true });
	var query = new URLSearchParams(location.search);
	var start = parseFloat(query.get("start") || "0");
	var count = parseInt(query.get("frames") || "40", 10);
	// The game's last `game: at` line, which the engine writes to the console's errors.
	var traced = null;
	var error = console.error;
	console.error = function () {
		var text = Array.prototype.join.call(arguments, " ");
		var m = /game: at (\S+) (\S+)/.exec(text);
		if (m) traced = { walked: parseFloat(m[1]), seconds: parseFloat(m[2]) };
		return error.apply(console, arguments);
	};
	function grab() {
		return new Promise(function (done) {
			requestAnimationFrame(function () {
				var canvas = document.getElementById("canvas");
				context.drawImage(canvas, 0, 0, W, H);
				var at = traced || { walked: window.walkWalked(), seconds: (window.walkWalked() - start) / 6.4 };
				done({ pixels: context.getImageData(0, 0, W, H).data, frame: canvas.toDataURL("image/png"), walked: at.walked, seconds: at.seconds });
			});
		});
	}
	function measure(a) {
		var cells = new Array(COLS * ROWS).fill(0), whole = 0, neon = 0, neonCount = 0;
		for (var y = 0; y < H; y++) {
			var row = Math.min(ROWS - 1, Math.floor(y * ROWS / H));
			for (var x = 0; x < W; x++) {
				var i = 4 * (y * W + x);
				var lum = (a[i] + a[i + 1] + a[i + 2]) / 3;
				cells[row * COLS + Math.min(COLS - 1, Math.floor(x * COLS / W))] += lum;
				whole += lum;
				if (a[i + 2] > 150 && a[i + 2] > a[i] + 60) { neon += lum; neonCount++; }
			}
		}
		var scaled = cells.map(function (c) { return Math.round(c / 1000); });
		return { cells: scaled, whole: Math.round(whole / 1000), neon: Math.round(neon / 1000), neon_pixels: neonCount };
	}
	// Tavern.letter_on's stutter window: (seconds + 2.1) mod 6.5 under 1.6.
	function misfiring(seconds) {
		var into = (seconds + 2.1) - 6.5 * Math.floor((seconds + 2.1) / 6.5);
		return into < 1.6;
	}
	function jumps(series) {
		var mean = series.reduce(function (a, v) { return a + v; }, 0) / series.length;
		var out = [0];
		for (var f = 1; f + 1 < series.length; f++) out.push(+(100 * Math.abs(series[f] - (series[f - 1] + series[f + 1]) / 2) / Math.max(1, mean)).toFixed(1));
		out.push(0);
		return out;
	}
	window.addEventListener("walk:shown", async function () {
		await wait(500);
		var shots = [];
		// The first frame read can still be one drawn while the page held the walk.
		for (var i = 0; i < count + 1; i++) shots.push(await grab());
		shots.shift();
		var m = shots.map(function (s) { return measure(s.pixels); });
		var report = { start: start, frames: [] };
		var series = { whole: m.map(function (r) { return r.whole; }), neon: m.map(function (r) { return r.neon; }) };
		for (var c = 0; c < COLS * ROWS; c++) series["cell" + c] = m.map(function (r) { return r.cells[c]; });
		var jumped = {};
		Object.keys(series).forEach(function (k) { jumped[k] = jumps(series[k]); });
		report.jump_mean_percent = {};
		report.jump_worst_percent = {};
		Object.keys(jumped).forEach(function (k) {
			var j = jumped[k].slice(1, -1);
			report.jump_mean_percent[k] = +(j.reduce(function (a, v) { return a + v; }, 0) / j.length).toFixed(2);
			report.jump_worst_percent[k] = Math.max.apply(null, j);
		});
		shots.forEach(function (s, f) {
			var seconds = s.seconds;
			var worstCell = 0;
			for (var c = 0; c < COLS * ROWS; c++) worstCell = Math.max(worstCell, jumped["cell" + c][f]);
			report.frames.push({ walked: +s.walked.toFixed(2), seconds: +seconds.toFixed(2), misfire: misfiring(seconds), whole: m[f].whole, neon: m[f].neon, neon_pixels: m[f].neon_pixels, whole_jump: jumped.whole[f], neon_jump: jumped.neon[f], worst_cell_jump: worstCell, cells: m[f].cells.join(" ") });
		});
		var keep = shots.map(function (s, k) { return k % 10 === 0; });
		report.frames.forEach(function (f, k) {
			if (f.worst_cell_jump > 5 || f.whole_jump > 5) for (var n = k - 1; n <= k + 1; n++) if (n >= 0 && n < keep.length) keep[n] = true;
		});
		for (var k = 0; k < shots.length; k++) if (keep[k]) await post("f" + String(k + 1).padStart(2, "0") + "-" + String(Math.round(shots[k].walked * 10)).padStart(4, "0"), { png: shots[k].frame });
		await post("approach", report);
		await post("done", { lines: [] });
	});
})();
