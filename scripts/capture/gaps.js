// Loaded before rocco.js by scripts/capture_frames.shale with probe=gaps.
// From the first frame, for 40 seconds, it records every engine frame (one
// queue submit): when it ended, the gap since the one before, and how long
// the animation frame callback that drew it ran on the page's thread. A long
// gap with a short callback is time spent outside the engine's frame: the
// browser's own work, garbage collection, or the GPU process. It posts
// gaps.json, with the page's console lines (where the Firefox profile in
// scripts/capture/user.js logs each garbage collection), then done.json.
(function () {
	var t0 = performance.now();
	var lines = [];
	["error", "warn", "log"].forEach(function (kind) {
		var original = console[kind];
		console[kind] = function () {
			lines.push(Math.round(performance.now() - t0) + " " + Array.from(arguments).map(String).join(" ").slice(0, 200));
			original.apply(console, arguments);
		};
	});
	var frames = [];
	var callback = null;
	var last = 0;
	if (window.GPUQueue) {
		var submit = GPUQueue.prototype.submit;
		GPUQueue.prototype.submit = function () {
			var r = submit.apply(this, arguments);
			var now = performance.now();
			if (callback) callback.submitted = true;
			frames.push({ at: Math.round(now - t0), gap: last ? +(now - last).toFixed(1) : 0, cpu: null });
			last = now;
			return r;
		};
	}
	var raf = window.requestAnimationFrame.bind(window);
	window.requestAnimationFrame = function (fn) {
		return raf(function (stamp) {
			var mine = { submitted: false };
			callback = mine;
			var start = performance.now();
			try { return fn(stamp); } finally {
				if (mine.submitted && frames.length) frames[frames.length - 1].cpu = +(performance.now() - start).toFixed(1);
				callback = null;
			}
		});
	};
	function wait(ms) { return new Promise(function (done) { setTimeout(done, ms); }); }
	function post(name, body) { return fetch("/capture/" + name, { method: "POST", body: JSON.stringify(body) }); }
	window.addEventListener("rocco:ready", async function () {
		var ready = Math.round(performance.now() - t0);
		await wait(40000);
		await post("gaps", { ready_at: ready, load: window.walkLoad || null, frames: frames, lines: lines.slice(0, 200) });
		await post("done", { lines: [] });
	});
})();
