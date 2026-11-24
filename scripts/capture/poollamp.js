// Loaded before rocco.js by scripts/capture_frames.shale with probe=poollamp,
// with a `?start=` in the query a little before the walker comes down the
// hall (start=470). Once the walk shows, it reads 24 frames in a row while
// the walk moves on, each up to a quarter second of the walk on a slow box,
// and measures the pool table's long lamp in each. In a band round it (x
// 380 to 660, y 215 to 280: the bar's lamps, the booths' and the jukebox lie
// outside it, the cloth below it) it finds the lamp's green shade, the
// pixels whose green passes their red by 12 and their blue by 8, and takes
// the light at its foot: over the shade's width, in the rows from y 248 to
// 275, which hold the shade's foot all along the walk (its lowest green row
// wanders a few rows as the green thins at its edge), each pixel's
// brightness past the wall's (the window's darkest pixel), summed, so a
// line of light split across two rows of pixels sums as it does on one.
//
// A steady lamp's light changes smoothly as the walker comes on; a lamp
// that a frame hits and the next misses jumps. The jump is each frame's
// second difference, |g(t) - (g(t-1) + g(t+1)) / 2|, as flicker.js measures
// the mast's guys, given as a share of the mean. It posts frames 1 to 6 of
// the band enlarged twice, frames 1, 12 and 24 whole, and poollamp.json,
// then done.
(function () {
	function wait(ms) { return new Promise(function (done) { setTimeout(done, ms); }); }
	function post(name, body) { return fetch("/capture/" + name, { method: "POST", body: JSON.stringify(body) }); }
	var BAND = { x: 380, y: 215, w: 280, h: 65 };
	var copy = document.createElement("canvas");
	copy.width = BAND.w;
	copy.height = BAND.h;
	var context = copy.getContext("2d", { willReadFrequently: true });
	function grab() {
		return new Promise(function (done) {
			requestAnimationFrame(function () {
				var canvas = document.getElementById("canvas");
				context.drawImage(canvas, BAND.x, BAND.y, BAND.w, BAND.h, 0, 0, BAND.w, BAND.h);
				done({ pixels: context.getImageData(0, 0, BAND.w, BAND.h).data, png: copy.toDataURL("image/png"), frame: canvas.toDataURL("image/png"), walked: window.walkWalked() });
			});
		});
	}
	function lamp(a) {
		var x0 = BAND.w, x1 = -1, low = -1;
		for (var y = 0; y < BAND.h; y++) {
			for (var x = 0; x < BAND.w; x++) {
				var i = 4 * (y * BAND.w + x);
				if (a[i + 1] > a[i] + 12 && a[i + 1] > a[i + 2] + 8) { x0 = Math.min(x0, x); x1 = Math.max(x1, x); low = Math.max(low, y); }
			}
		}
		if (x1 < 0) return { n: 0, sum: 0, shade: null };
		var sum = 0, wall = 255, lums = [];
		for (var yy = 248 - BAND.y; yy <= 275 - BAND.y; yy++) {
			for (var xx = x0; xx <= x1; xx++) {
				var j = 4 * (yy * BAND.w + xx);
				var lum = (a[j] + a[j + 1] + a[j + 2]) / 3;
				lums.push(lum);
				wall = Math.min(wall, lum);
			}
		}
		for (var l of lums) sum += l - wall;
		return { n: Math.round(sum), sum: Math.round(sum), shade: [BAND.x + x0, BAND.x + x1, BAND.y + low] };
	}
	function enlarged(png) {
		return new Promise(function (done) {
			var image = new Image();
			image.onload = function () {
				var out = document.createElement("canvas");
				out.width = BAND.w * 2;
				out.height = BAND.h * 2;
				var g = out.getContext("2d");
				g.imageSmoothingEnabled = false;
				g.drawImage(image, 0, 0, out.width, out.height);
				done(out.toDataURL("image/png"));
			};
			image.src = png;
		});
	}
	window.addEventListener("walk:shown", async function () {
		await wait(1500);
		var shots = [];
		// The first frame read can still be one drawn while the page held the walk.
		for (var i = 0; i < 25; i++) shots.push(await grab());
		shots.shift();
		var counts = shots.map(function (s) { return lamp(s.pixels); });
		var mean = counts.reduce(function (a, c) { return a + c.n; }, 0) / counts.length;
		var second = 0, worst = 0;
		for (var f = 1; f + 1 < counts.length; f++) {
			var d = Math.abs(counts[f].n - (counts[f - 1].n + counts[f + 1].n) / 2);
			second += d;
			worst = Math.max(worst, d);
		}
		second /= counts.length - 2;
		var dark = counts.filter(function (c) { return c.n === 0; }).length;
		for (var k = 0; k < 6; k++) await post("band-" + (k + 1), { png: await enlarged(shots[k].png) });
		for (var m of [0, 11, 23]) await post("frame-" + (m + 1), { png: shots[m].frame });
		await post("poollamp", {
			mean_glow: +mean.toFixed(1),
			second_difference_mean: +second.toFixed(2),
			second_difference_worst: +worst.toFixed(1),
			jump_percent_of_mean: mean > 0 ? +(100 * second / mean).toFixed(1) : null,
			frames_with_no_glow: dark,
			glow: counts.map(function (c) { return c.n; }),
			shade: counts.map(function (c) { return c.shade ? c.shade.join(" ") : "-"; }),
			walked: shots.map(function (s) { return +s.walked.toFixed(1); }),
		});
		await post("done", { lines: [] });
	});
})();
