// Loaded before rocco.js by scripts/capture_frames.shale with probe=stare,
// with a `?start=` in the query just short of the late model's stare
// (start=400: the walker a pace inside the doors). Once the walk shows, it
// saves `frames=` frames in a row (30 unset) while the walk moves on, each
// named by the metres walked (f<nn>-<metres>.png), and stare.json: for each
// frame, the mean brightness (0 to 255) of a 6 by 4 grid over the picture
// and the share of its pixels past 240, so a glow that floods the wall
// behind the robot shows as a cell that brightens with the stare. With
// `pause=1` it presses Space first and waits 4 s, so the frames are one
// moment, steady, and a change between runs is the change made.
(function () {
	function wait(ms) { return new Promise(function (done) { setTimeout(done, ms); }); }
	function post(name, body) { return fetch("/capture/" + name, { method: "POST", body: JSON.stringify(body) }); }
	var copy = document.createElement("canvas");
	var context = copy.getContext("2d", { willReadFrequently: true });
	function grab() {
		return new Promise(function (done) {
			requestAnimationFrame(function () {
				var canvas = document.getElementById("canvas");
				copy.width = canvas.width;
				copy.height = canvas.height;
				context.drawImage(canvas, 0, 0);
				done({ pixels: context.getImageData(0, 0, copy.width, copy.height).data, w: copy.width, h: copy.height, png: canvas.toDataURL("image/png"), walked: window.walkWalked() });
			});
		});
	}
	function grid(s) {
		var cols = 6, rows = 4, cells = [];
		for (var r = 0; r < rows; r++) {
			var row = [];
			for (var c = 0; c < cols; c++) {
				var x0 = Math.floor(c * s.w / cols), x1 = Math.floor((c + 1) * s.w / cols);
				var y0 = Math.floor(r * s.h / rows), y1 = Math.floor((r + 1) * s.h / rows);
				var sum = 0, n = 0, hot = 0;
				for (var y = y0; y < y1; y += 2) for (var x = x0; x < x1; x += 2) {
					var i = 4 * (y * s.w + x);
					var lum = (s.pixels[i] + s.pixels[i + 1] + s.pixels[i + 2]) / 3;
					sum += lum; n += 1;
					if (lum > 240) hot += 1;
				}
				row.push(Math.round(sum / n) + (hot > 0 ? "/" + (100 * hot / n).toFixed(1) + "%" : ""));
			}
			cells.push(row.join(" "));
		}
		return cells;
	}
	window.addEventListener("walk:shown", async function () {
		var query = new URLSearchParams(window.location.search);
		var count = Number(query.get("frames") || "30");
		if (query.get("pause") === "1") {
			window.dispatchEvent(new KeyboardEvent("keydown", { code: "Space", key: " ", bubbles: true }));
			setTimeout(function () { window.dispatchEvent(new KeyboardEvent("keyup", { code: "Space", key: " ", bubbles: true })); }, 120);
			await wait(4000);
		}
		await wait(500);
		var report = [];
		for (var i = 0; i < count; i++) {
			var s = await grab();
			var at = String(Math.round(s.walked * 10) / 10);
			await post("f" + String(i).padStart(2, "0") + "-" + at, { png: s.png });
			report.push({ frame: i, walked: +s.walked.toFixed(2), grid: grid(s) });
		}
		await post("stare", { frames: report });
		await post("done", { lines: [] });
	});
})();
