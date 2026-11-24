// Loaded before rocco.js by scripts/capture_frames.shale with probe=snout,
// with a `?start=` in the query as the walker comes up to the bar (start=545:
// the frames begin as the eye comes down the bar toward the barkeep, who
// faces it, and end as the barkeep turns away to the back bar). Once the walk
// shows, it reads 24 frames in a row while the walk moves on, each a quarter
// second of the walk on a slow box, and looks at a band round the barkeep's
// head and shoulders all along that way (x 300 to 620, y 175 to 300: the
// lamp's bulb and the neon's letters lie above it, the counter below).
//
// In each frame it sums the band's hot light: each warm pixel (red past blue
// by 10, so never the neon's blue) brighter than 200 (of 255) adds what it
// passes 200 by, so a glint off the snout's top counts and the back bar's
// glow, which stays under it, does not. A highlight that a frame hits and
// the next misses shows as a jump from frame to frame: the jump is each
// frame's second difference, |h(t) - (h(t-1) + h(t+1)) / 2|, as poollamp.js
// measures the pool table's lamp. It posts frames 1, 12 and 24 whole, the
// band of frames 1 to 12 enlarged twice with its hot pixels marked green,
// and snout.json, then done.
(function () {
	function wait(ms) { return new Promise(function (done) { setTimeout(done, ms); }); }
	function post(name, body) { return fetch("/capture/" + name, { method: "POST", body: JSON.stringify(body) }); }
	var BAND = { x: 300, y: 175, w: 320, h: 125 };
	var copy = document.createElement("canvas");
	copy.width = BAND.w;
	copy.height = BAND.h;
	var context = copy.getContext("2d", { willReadFrequently: true });
	function grab() {
		return new Promise(function (done) {
			requestAnimationFrame(function () {
				var canvas = document.getElementById("canvas");
				context.drawImage(canvas, BAND.x, BAND.y, BAND.w, BAND.h, 0, 0, BAND.w, BAND.h);
				done({ pixels: context.getImageData(0, 0, BAND.w, BAND.h).data, frame: canvas.toDataURL("image/png"), walked: window.walkWalked() });
			});
		});
	}
	// What pixel i adds to the hot light: 0 unless warm and past 200.
	function heat(a, i) {
		var lum = (a[i] + a[i + 1] + a[i + 2]) / 3;
		return a[i] > a[i + 2] + 10 && lum > 200 ? lum - 200 : 0;
	}
	function hot(a) {
		var sum = 0, n = 0, top = 0;
		for (var i = 0; i < a.length; i += 4) {
			var h = heat(a, i);
			if (h > 0) { sum += h; n += 1; top = Math.max(top, h); }
		}
		return { sum: Math.round(sum), n: n, top: Math.round(top) };
	}
	// The band with its hot pixels marked in pure green, enlarged twice.
	function marked(a) {
		var image = context.createImageData(BAND.w, BAND.h);
		for (var i = 0; i < a.length; i += 4) {
			var h = heat(a, i) > 0;
			image.data[i] = h ? 0 : a[i];
			image.data[i + 1] = h ? 255 : a[i + 1];
			image.data[i + 2] = h ? 0 : a[i + 2];
			image.data[i + 3] = 255;
		}
		context.putImageData(image, 0, 0);
		return enlarged(copy.toDataURL("image/png"));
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
		var counts = shots.map(function (s) { return hot(s.pixels); });
		var mean = counts.reduce(function (a, c) { return a + c.sum; }, 0) / counts.length;
		var second = 0, worst = 0;
		for (var f = 1; f + 1 < counts.length; f++) {
			var d = Math.abs(counts[f].sum - (counts[f - 1].sum + counts[f + 1].sum) / 2);
			second += d;
			worst = Math.max(worst, d);
		}
		second /= counts.length - 2;
		for (var m of [0, 11, 23]) await post("frame-" + (m + 1), { png: shots[m].frame });
		for (var k = 0; k < 12; k++) await post("hot-" + String(k + 1).padStart(2, "0"), { png: await marked(shots[k].pixels) });
		await post("snout", {
			hot_light_mean: +mean.toFixed(1),
			hot_light_second_difference_mean: +second.toFixed(1),
			hot_light_second_difference_worst: +worst.toFixed(1),
			hot_light: counts.map(function (c) { return c.sum; }),
			hot_pixels: counts.map(function (c) { return c.n; }),
			hottest: counts.map(function (c) { return c.top; }),
			walked: shots.map(function (s) { return +s.walked.toFixed(1); }),
		});
		await post("done", { lines: [] });
	});
})();
