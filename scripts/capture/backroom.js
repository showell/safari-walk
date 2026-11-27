// Loaded before rocco.js by scripts/capture_frames.shale with probe=backroom,
// with a `?start=` in the query in the back room's stretch of the walk (P is
// 645 m; start=732 comes through the curtain, start=777 stands at the ring,
// start=792 sees the red's tail kick). Once the walk shows, it pauses and
// saves a frame from where the walk stands (still-<metres>.png), then walks
// on and reads 32 frames in a row, each up to a quarter second of the walk
// on a slow box. It saves frames 1, 8, 16, 24 and 32 (frame-<n>-<metres>.png)
// and measures each frame's brightness in a grid of 4 by 3 regions (a
// copy of the picture shrunk to 96 by 60, each pixel's mean of red, green
// and blue). A steady scene changes smoothly as the fight moves and the
// walker comes on; a light or a sliver that one frame hits and the next
// misses jumps. The jump is each region's second difference in time,
// |b(t) - (b(t-1) + b(t+1)) / 2|, posted as its mean and worst with the
// region's mean brightness in backroom.json, with the walk's place at each
// frame. Then done.
(function () {
	function wait(ms) { return new Promise(function (done) { setTimeout(done, ms); }); }
	function post(name, body) { return fetch("/capture/" + name, { method: "POST", body: JSON.stringify(body) }); }
	function press(code, key) {
		var init = { code: code, key: key, bubbles: true, cancelable: true };
		window.dispatchEvent(new KeyboardEvent("keydown", init));
		setTimeout(function () { window.dispatchEvent(new KeyboardEvent("keyup", init)); }, 120);
	}
	var SMALL = { w: 96, h: 60 };
	var copy = document.createElement("canvas");
	copy.width = SMALL.w;
	copy.height = SMALL.h;
	var context = copy.getContext("2d", { willReadFrequently: true });
	function grab() {
		return new Promise(function (done) {
			requestAnimationFrame(function () {
				var canvas = document.getElementById("canvas");
				context.drawImage(canvas, 0, 0, SMALL.w, SMALL.h);
				done({ pixels: context.getImageData(0, 0, SMALL.w, SMALL.h).data, frame: canvas.toDataURL("image/png"), walked: window.walkWalked() });
			});
		});
	}
	function grid(a) {
		var cells = [];
		for (var gy = 0; gy < 3; gy++) {
			for (var gx = 0; gx < 4; gx++) {
				var sum = 0, n = 0;
				for (var y = gy * 20; y < gy * 20 + 20; y++) {
					for (var x = gx * 24; x < gx * 24 + 24; x++) {
						var i = 4 * (y * SMALL.w + x);
						sum += (a[i] + a[i + 1] + a[i + 2]) / 3;
						n++;
					}
				}
				cells.push(sum / n);
			}
		}
		return cells;
	}
	function metres(walked) { return String(Math.round(walked)).padStart(3, "0"); }
	window.addEventListener("walk:shown", async function () {
		await wait(1500);
		press("Space", " ");
		await wait(3000);
		var still = await grab();
		await post("still-" + metres(still.walked), { png: still.frame });
		press("Space", " ");
		await wait(500);
		var shots = [];
		for (var i = 0; i < 33; i++) shots.push(await grab());
		shots.shift();
		for (var k of [0, 7, 15, 23, 31]) await post("frame-" + String(k + 1).padStart(2, "0") + "-" + metres(shots[k].walked), { png: shots[k].frame });
		var cells = shots.map(function (s) { return grid(s.pixels); });
		var regions = [];
		for (var r = 0; r < 12; r++) {
			var mean = 0, second = 0, worst = 0;
			for (var f = 0; f < cells.length; f++) mean += cells[f][r];
			mean /= cells.length;
			for (var g = 1; g + 1 < cells.length; g++) {
				var d = Math.abs(cells[g][r] - (cells[g - 1][r] + cells[g + 1][r]) / 2);
				second += d;
				worst = Math.max(worst, d);
			}
			second /= cells.length - 2;
			regions.push({ region: "col " + (r % 4 + 1) + " row " + (Math.floor(r / 4) + 1), mean: +mean.toFixed(1), jump_mean: +second.toFixed(2), jump_worst: +worst.toFixed(1) });
		}
		await post("backroom", { regions: regions, walked: shots.map(function (s) { return +s.walked.toFixed(1); }) });
		await post("done", { lines: [] });
	});
})();
