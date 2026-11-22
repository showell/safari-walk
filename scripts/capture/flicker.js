// Loaded before rocco.js by scripts/capture_frames.shale with probe=flicker.
// It jumps to the near mast (4), waits, then reads 12 frames in a row while
// the walk moves on, each a quarter second of the walk on a slow box (the
// engine's clock takes at most that a frame). It looks at a patch of sky
// that the near mast's guys cross, with no trees and none of the blinking
// lamps: 240 by 120 pixels at the top right.
//
// The flicker is each pixel's second difference in time, |p(t) - (p(t-1) +
// p(t+1)) / 2|, over the frames: a wire gliding across the patch changes a
// pixel at a steady rate, which leaves no second difference, while a pixel
// that a thin wire hits in one frame, misses in the next and hits again
// leaves a large one. It gives the mean (0 to 255) and the share of pixels
// above 32 in a frame, in percent. It posts the first two frames of the patch and a
// picture of their difference, then flicker.json, then done.
(function () {
	function wait(ms) { return new Promise(function (done) { setTimeout(done, ms); }); }
	function post(name, body) { return fetch("/capture/" + name, { method: "POST", body: JSON.stringify(body) }); }
	function press(code, key) {
		var init = { code: code, key: key, bubbles: true, cancelable: true };
		window.dispatchEvent(new KeyboardEvent("keydown", init));
		setTimeout(function () { window.dispatchEvent(new KeyboardEvent("keyup", init)); }, 120);
	}
	var REGION = { x: 560, y: 0, w: 240, h: 120 };
	var copy = document.createElement("canvas");
	copy.width = REGION.w;
	copy.height = REGION.h;
	var context = copy.getContext("2d", { willReadFrequently: true });
	function grab() {
		return new Promise(function (done) {
			requestAnimationFrame(function () {
				var canvas = document.getElementById("canvas");
				context.drawImage(canvas, REGION.x, REGION.y, REGION.w, REGION.h, 0, 0, REGION.w, REGION.h);
				done({ pixels: context.getImageData(0, 0, REGION.w, REGION.h).data, png: copy.toDataURL("image/png") });
			});
		});
	}
	function compare(a, b) {
		var sum = 0, popped = 0, n = a.length / 4;
		for (var i = 0; i < a.length; i += 4) {
			var d = (Math.abs(a[i] - b[i]) + Math.abs(a[i + 1] - b[i + 1]) + Math.abs(a[i + 2] - b[i + 2])) / 3;
			sum += d;
			if (d > 64) popped += 1;
		}
		return { mean: sum / n, popped: popped / n };
	}
	function ink(a) {
		var lum = [];
		for (var i = 0; i < a.length; i += 4) lum.push((a[i] + a[i + 1] + a[i + 2]) / 3);
		var sorted = lum.slice().sort(function (x, y) { return x - y; });
		var sky = sorted[Math.floor(sorted.length / 2)];
		return lum.reduce(function (s, v) { return s + Math.abs(v - sky); }, 0);
	}
	function differencePng(a, b) {
		var image = context.createImageData(REGION.w, REGION.h);
		for (var i = 0; i < a.length; i += 4) {
			var d = Math.min(255, 4 * (Math.abs(a[i] - b[i]) + Math.abs(a[i + 1] - b[i + 1]) + Math.abs(a[i + 2] - b[i + 2])) / 3);
			image.data[i] = image.data[i + 1] = image.data[i + 2] = d;
			image.data[i + 3] = 255;
		}
		context.putImageData(image, 0, 0);
		return copy.toDataURL("image/png");
	}
	// The page holds the walk at its start until the frames come steadily,
	// then sends walk:shown.
	window.addEventListener("walk:shown", async function () {
		await wait(2000);
		press("Digit4", "4");
		await wait(4000);
		var shots = [];
		// The first frame read can still be one drawn before the jump.
		for (var i = 0; i < 13; i++) shots.push(await grab());
		shots.shift();
		var pairs = [];
		for (var j = 1; j < shots.length; j++) pairs.push(compare(shots[j - 1].pixels, shots[j].pixels));
		var second = 0, jumpy = 0, counted = 0;
		for (var f = 1; f + 1 < shots.length; f++) {
			var a = shots[f - 1].pixels, b = shots[f].pixels, c = shots[f + 1].pixels;
			for (var q = 0; q < b.length; q += 4) {
				var d = 0;
				for (var ch = 0; ch < 3; ch++) d += Math.abs(b[q + ch] - (a[q + ch] + c[q + ch]) / 2);
				d /= 3;
				second += d;
				if (d > 32) jumpy += 1;
				counted += 1;
			}
		}
		var inks = shots.map(function (s) { return ink(s.pixels); });
		var inkMean = inks.reduce(function (a, v) { return a + v; }, 0) / inks.length;
		var jumps = 0;
		for (var k = 1; k < inks.length; k++) jumps += Math.abs(inks[k] - inks[k - 1]);
		var flicker = 100 * (jumps / (inks.length - 1)) / inkMean;
		var mean = pairs.reduce(function (a, p) { return a + p.mean; }, 0) / pairs.length;
		var popped = pairs.reduce(function (a, p) { return a + p.popped; }, 0) / pairs.length;
		await post("frame-1", { png: shots[0].png });
		await post("frame-2", { png: shots[1].png });
		await post("difference", { png: differencePng(shots[0].pixels, shots[1].pixels) });
		await post("flicker", { second_difference_mean: +(second / counted).toFixed(3), jumpy_pixels_percent: +(100 * jumpy / counted).toFixed(3), ink_change_percent: +flicker.toFixed(2), ink: inks.map(function (v) { return Math.round(v); }), pairs: pairs.length, mean_change: +mean.toFixed(3), popped_share_percent: +(100 * popped).toFixed(3), each: pairs.map(function (p) { return +(100 * p.popped).toFixed(2); }) });
		await post("done", { lines: [] });
	});
})();
