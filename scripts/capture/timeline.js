// Loaded before rocco.js by scripts/capture_frames.shale with probe=timeline.
// It presses no keys. It times the load by phase (the downloads, the wasm
// compile, the WebGPU calls, the first frame), then watches the walk as it
// plays: a frame at each of `moments` (seconds after the first frame), how
// much the picture changed since the one before, and the gaps between
// animation frames. It posts each frame and, last, timeline.json.
(function () {
	var t0 = performance.now();
	var lines = [];
	function now() { return Math.round(performance.now() - t0); }
	["error", "warn", "log"].forEach(function (kind) {
		var original = console[kind];
		console[kind] = function () {
			lines.push(now() + " " + kind[0].toUpperCase() + " " + Array.from(arguments).map(String).join(" ").slice(0, 300));
			original.apply(console, arguments);
		};
	});
	window.addEventListener("error", function (e) { lines.push(now() + " X " + e.message); });

	var marks = {};
	function mark(name) { if (!(name in marks)) marks[name] = now(); }

	// The wasm compile and instantiate.
	["instantiateStreaming", "instantiate", "compileStreaming", "compile"].forEach(function (name) {
		var original = WebAssembly[name];
		if (!original) return;
		WebAssembly[name] = function () {
			mark("wasm_" + name + "_start");
			return original.apply(WebAssembly, arguments).then(function (r) { mark("wasm_" + name + "_end"); return r; });
		};
	});

	// The WebGPU calls: how many, and how long their own JS calls take. The
	// GPU process does the real work later, so the first frame's time holds it.
	var gpu = {};
	function timeGpu(proto, name) {
		if (!proto || !proto[name]) return;
		var original = proto[name];
		gpu[name] = { calls: 0, ms: 0, first: -1, last: -1 };
		proto[name] = function () {
			var g = gpu[name];
			var start = performance.now();
			if (g.first < 0) g.first = now();
			var r = original.apply(this, arguments);
			var d = arguments[0];
			if (name === "createShaderModule" && d) g.sizes = (g.sizes || []).concat([(d.label || "") + ":" + (d.code || "").length]);
			if (name === "createRenderPipeline" && d) g.labels = (g.labels || []).concat([(d.label || "?") + "/" + ((d.fragment && d.fragment.targets) ? d.fragment.targets.length : 0)]);
			g.calls += 1;
			g.ms += performance.now() - start;
			g.last = now();
			return r;
		};
	}
	if (window.GPUDevice) {
		["createShaderModule", "createRenderPipeline", "createRenderPipelineAsync", "createTexture", "createBuffer", "createBindGroup"].forEach(function (n) { timeGpu(GPUDevice.prototype, n); });
	}
	if (window.GPUQueue) {
		["writeTexture", "writeBuffer", "submit"].forEach(function (n) { timeGpu(GPUQueue.prototype, n); });
	}

	function wait(ms) { return new Promise(function (done) { setTimeout(done, ms); }); }

	function post(name, body) {
		return fetch("/capture/" + name, { method: "POST", body: JSON.stringify(body) });
	}

	// The canvas, small, inside an animation frame so the picture is there.
	var small = document.createElement("canvas");
	small.width = 160;
	small.height = 90;
	var smallContext = small.getContext("2d", { willReadFrequently: true });
	function grab() {
		return new Promise(function (done) {
			requestAnimationFrame(function () {
				var canvas = document.getElementById("canvas");
				smallContext.drawImage(canvas, 0, 0, 160, 90);
				done({ png: canvas.toDataURL("image/png"), pixels: smallContext.getImageData(0, 0, 160, 90).data });
			});
		});
	}

	// The mean change per channel, 0 to 255, over the lower half (the road and
	// the near verges, which a walking eye moves past fastest) and the whole.
	function change(a, b) {
		if (!a) return null;
		var low = 0, all = 0, n = 0, m = 0;
		for (var i = 0; i < a.length; i += 4) {
			var d = (Math.abs(a[i] - b[i]) + Math.abs(a[i + 1] - b[i + 1]) + Math.abs(a[i + 2] - b[i + 2])) / 3;
			all += d; n += 1;
			if (i >= a.length / 2) { low += d; m += 1; }
		}
		return { lower_half: +(low / m).toFixed(2), whole: +(all / n).toFixed(2) };
	}

	var gaps = [];
	function watchGaps(ms) {
		var start = performance.now(), last = start;
		function tick(t) {
			gaps.push(Math.round(t - last));
			last = t;
			if (t - start < ms) requestAnimationFrame(tick);
		}
		requestAnimationFrame(tick);
	}

	var moments = (window.TIMELINE_MOMENTS || "0.3:start,4:early,12:zebra,45:sunset,80:dusk").split(",").map(function (s) {
		var p = s.split(":");
		return { at: parseFloat(p[0]), name: p[1] };
	});

	async function run() {
		var ready = performance.now();
		watchGaps(10000);
		var previous = null;
		var frames = [];
		for (var i = 0; i < moments.length; i++) {
			var m = moments[i];
			var due = ready + m.at * 1000 - performance.now();
			if (due > 0) await wait(due);
			var shot = await grab();
			frames.push({ name: m.name, at_ms: now(), change_since_last: change(previous, shot.pixels) });
			previous = shot.pixels;
			await post(m.name, { png: shot.png });
		}
		var resources = performance.getEntriesByType("resource").map(function (r) {
			return { name: r.name.split("/").pop(), start: Math.round(r.startTime - t0), end: Math.round(r.responseEnd - t0), bytes: r.transferSize || r.encodedBodySize };
		});
		var g = {};
		Object.keys(gpu).forEach(function (k) { g[k] = { calls: gpu[k].calls, ms: Math.round(gpu[k].ms), first: gpu[k].first, last: gpu[k].last, sizes: gpu[k].sizes, labels: gpu[k].labels }; });
		var long = gaps.filter(function (x) { return x > 50; });
		await post("timeline", {
			marks: marks,
			resources: resources,
			gpu: g,
			frames: frames,
			// miniaudio's web backend keeps each device's AudioContext here.
			audio_contexts: window.miniaudio ? miniaudio.devices.filter(function (d) { return d && d.webaudio; }).length : "no miniaudio",
			gaps_first_10s: { frames: gaps.length, over_50ms: long.length, longest: Math.max.apply(null, gaps.concat([0])), first_20: gaps.slice(0, 20) },
			lines: lines.slice(0, 80),
		});
		await post("done", { lines: [] });
	}

	window.addEventListener("rocco:ready", function () { mark("ready"); run(); });
	["rocco:unsupported", "rocco:stopped"].forEach(function (name) {
		window.addEventListener(name, function (e) {
			lines.push(name + " " + JSON.stringify(e.detail || null));
			post("timeline", { marks: marks, lines: lines }).then(function () { post("done", { lines: [] }); });
		});
	});
	document.addEventListener("DOMContentLoaded", function () { mark("dom"); });
})();
