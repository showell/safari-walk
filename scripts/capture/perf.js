// Loaded before rocco.js by scripts/capture_frames.shale with probe=perf.
// It measures what each animation frame costs, as far as a page can see it:
// - the engine's own frame (the requestAnimationFrame callback: Roc's step
//   and view for each fixed step, then the host's render submit) in CPU ms;
// - the WebGPU work it records: render passes (depth-only ones are the
//   shadow maps), draw calls, instances, triangles, pipeline switches and
//   bytes written to buffers;
// - every shader module and pipeline made after the first frame, with when
//   and how long its call took, since a pipeline made mid-walk is a likely
//   long frame on a real GPU;
// - the gaps between frames.
// It walks from the start for `walk_s` seconds, then presses 4, 1, 2 and 3
// (the near mast, the first zebra, sunset, dusk) and watches each for
// `segment_s` seconds, saving a frame of each. It posts perf.json, then done.
(function () {
	var t0 = performance.now();
	var walkS = 20, segmentS = 12;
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

	var segment = "load";
	var ready = false;
	var frame = null;
	var frames = [];
	var made = [];
	function fresh() {
		return { segment: segment, passes: 0, depth_passes: 0, draws: 0, shadow_draws: 0, instances: 0, triangles: 0, shadow_triangles: 0, pipelines_set: 0, buffer_bytes: 0, made: 0, labels: [] };
	}
	var outside = fresh();
	function current() { return frame || outside; }

	function wrap(proto, name, around) {
		if (!proto || !proto[name]) return;
		var original = proto[name];
		proto[name] = function () { return around.call(this, original, arguments); };
	}
	// The GPU's time for each render pass, through timestamp queries where
	// the adapter has them: the device is asked for "timestamp-query", each
	// pass of an engine frame gets timestampWrites, the encoder resolves them
	// as it finishes, and a mapped copy reads them back after the submit.
	var QUERY_PASSES = 64;
	var timer = { set: null, resolve: null, free: [], used: 0, labels: [], reads: [] };
	function timerInit(device) {
		timer.set = device.createQuerySet({ type: "timestamp", count: QUERY_PASSES * 2 });
		timer.resolve = device.createBuffer({ size: QUERY_PASSES * 16, usage: GPUBufferUsage.QUERY_RESOLVE | GPUBufferUsage.COPY_SRC });
		for (var i = 0; i < 4; i++) timer.free.push(device.createBuffer({ size: QUERY_PASSES * 16, usage: GPUBufferUsage.MAP_READ | GPUBufferUsage.COPY_DST }));
	}
	function timerRead(read) {
		read.buffer.mapAsync(GPUMapMode.READ).then(function () {
			var t = new BigInt64Array(read.buffer.getMappedRange(0, read.count * 16));
			var sum = 0, passes = {};
			for (var i = 0; i < read.count; i++) {
				var ms = Number(t[2 * i + 1] - t[2 * i]) / 1e6;
				sum += ms;
				passes[read.labels[i]] = (passes[read.labels[i]] || 0) + ms;
			}
			read.frame.gpu_ms = +sum.toFixed(3);
			read.frame.gpu_passes = passes;
			read.buffer.unmap();
			timer.free.push(read.buffer);
		}, function () { timer.free.push(read.buffer); });
	}
	if (window.GPUCommandEncoder) {
		wrap(GPUCommandEncoder.prototype, "finish", function (original, args) {
			if (timer.used > 0) {
				if (timer.free.length > 0 && frame) {
					var buffer = timer.free.pop();
					this.resolveQuerySet(timer.set, 0, timer.used * 2, timer.resolve, 0);
					this.copyBufferToBuffer(timer.resolve, 0, buffer, 0, timer.used * 16);
					timer.reads.push({ buffer: buffer, count: timer.used, labels: timer.labels, frame: frame });
				}
				timer.used = 0;
				timer.labels = [];
			}
			return original.apply(this, args);
		});
		wrap(GPUCommandEncoder.prototype, "beginRenderPass", function (original, args) {
			var d = args[0] || {};
			if (timer.set && frame && timer.used < QUERY_PASSES && !d.timestampWrites) {
				var i = timer.used++;
				timer.labels.push(d.label || "?");
				args = [Object.assign({}, d, { timestampWrites: { querySet: timer.set, beginningOfPassWriteIndex: 2 * i, endOfPassWriteIndex: 2 * i + 1 } })];
			}
			var pass = original.apply(this, args);
			var depthOnly = !d.colorAttachments || d.colorAttachments.filter(function (c) { return c; }).length === 0;
			var f = current();
			f.passes += 1;
			if (depthOnly) f.depth_passes += 1;
			f.labels.push(d.label || "?");
			pass.__depthOnly = depthOnly;
			return pass;
		});
	}
	if (window.GPURenderPassEncoder) {
		var P = GPURenderPassEncoder.prototype;
		function counted(indexed) {
			return function (original, args) {
				var f = current();
				var count = args[0] || 0, instances = args[1] === undefined ? 1 : args[1];
				var tris = Math.floor(count / 3) * instances;
				f.draws += 1;
				f.instances += instances;
				f.triangles += tris;
				if (this.__depthOnly) { f.shadow_draws += 1; f.shadow_triangles += tris; }
				return original.apply(this, args);
			};
		}
		wrap(P, "draw", counted(false));
		wrap(P, "drawIndexed", counted(true));
		wrap(P, "setPipeline", function (original, args) { current().pipelines_set += 1; return original.apply(this, args); });
	}
	if (window.GPUQueue) {
		wrap(GPUQueue.prototype, "submit", function (original, args) {
			var r = original.apply(this, args);
			var reads = timer.reads;
			timer.reads = [];
			reads.forEach(timerRead);
			return r;
		});
		wrap(GPUQueue.prototype, "writeBuffer", function (original, args) {
			var size = args[4] !== undefined ? args[4] : (args[2] && args[2].byteLength) || 0;
			current().buffer_bytes += size;
			return original.apply(this, args);
		});
	}
	var features = [];
	if (window.GPUAdapter) {
		wrap(GPUAdapter.prototype, "requestDevice", function (original, args) {
			var timed = false;
			try { this.features.forEach(function (f) { features.push(f); }); timed = this.features.has("timestamp-query"); } catch (e) { features.push("? " + e.message); }
			var d = Object.assign({}, args[0] || {});
			var wanted = Array.from(d.requiredFeatures || []);
			if (timed && wanted.indexOf("timestamp-query") < 0) d.requiredFeatures = wanted.concat(["timestamp-query"]);
			return original.call(this, d).then(function (device) {
				if (timed) timerInit(device);
				return device;
			});
		});
	}
	if (window.GPUDevice) {
		["createShaderModule", "createRenderPipeline", "createRenderPipelineAsync", "createComputePipeline", "createTexture", "createBuffer"].forEach(function (name) {
			wrap(GPUDevice.prototype, name, function (original, args) {
				var start = performance.now();
				var r = original.apply(this, args);
				if (ready) {
					var d = args[0] || {};
					var size = name === "createBuffer" ? d.size : name === "createTexture" && d.size ? JSON.stringify(d.size) + "x" + (d.mipLevelCount || 1) + " " + d.format : undefined;
					made.push({ what: name, label: d.label || "", size: size, segment: segment, at_ms: now(), call_ms: +(performance.now() - start).toFixed(1), frame: frames.length });
					current().made += 1;
				}
				return r;
			});
		});
	}

	// The engine's frame is its requestAnimationFrame callback.
	var raf = window.requestAnimationFrame.bind(window);
	var lastStart = 0;
	window.requestAnimationFrame = function (callback) {
		return raf(function (stamp) {
			if (!ready) return callback(stamp);
			frame = fresh();
			var start = performance.now();
			try { return callback(stamp); } finally {
				frame.cpu_ms = +(performance.now() - start).toFixed(2);
				if (frame.passes > 0) {
					frame.gap_ms = lastStart ? +(start - lastStart).toFixed(1) : 0;
					lastStart = start;
				}
				frames.push(frame);
				frame = null;
			}
		});
	};

	function wait(ms) { return new Promise(function (done) { setTimeout(done, ms); }); }
	function post(name, body) { return fetch("/capture/" + name, { method: "POST", body: JSON.stringify(body) }); }
	function press(code, key) {
		var init = { code: code, key: key, bubbles: true, cancelable: true };
		window.dispatchEvent(new KeyboardEvent("keydown", init));
		setTimeout(function () { window.dispatchEvent(new KeyboardEvent("keyup", init)); }, 120);
	}

	function stat(list, key) {
		var v = list.map(function (f) { return f[key]; }).sort(function (a, b) { return a - b; });
		if (v.length === 0) return null;
		var sum = v.reduce(function (a, b) { return a + b; }, 0);
		return { mean: +(sum / v.length).toFixed(1), p50: v[Math.floor(v.length / 2)], max: v[v.length - 1] };
	}
	// Each pass label's mean GPU ms a frame, over the frames that were timed.
	function passMeans(list) {
		var timed = list.filter(function (f) { return f.gpu_passes; });
		var sums = {};
		timed.forEach(function (f) { Object.keys(f.gpu_passes).forEach(function (k) { sums[k] = (sums[k] || 0) + f.gpu_passes[k]; }); });
		Object.keys(sums).forEach(function (k) { sums[k] = +(sums[k] / timed.length).toFixed(2); });
		// The main pass against the passes whose work is the same in every
		// frame (bloom, post, blit: the screen's size alone), so a box busy
		// with other work, which slows them all, leaves the ratio alone.
		var fixed = (sums.bloom || 0) + (sums.post || 0) + (sums.blit || 0);
		if (fixed > 0) {
			sums.main_vs_fixed = +((sums.main || 0) / fixed).toFixed(2);
			sums.shadow_vs_fixed = +((sums.shadow || 0) / fixed).toFixed(2);
		}
		return sums;
	}
	function summary(name) {
		// The page's own animation callbacks (the loading line) record no
		// pass; the engine's always do.
		var list = frames.filter(function (f) { return f.segment === name && f.passes > 0; });
		var gaps = list.slice(1);
		return {
			frames: list.length,
			gap_ms: stat(gaps, "gap_ms"),
			cpu_ms: stat(list, "cpu_ms"),
			passes: stat(list, "passes"),
			depth_passes: stat(list, "depth_passes"),
			draws: stat(list, "draws"),
			shadow_draws: stat(list, "shadow_draws"),
			instances: stat(list, "instances"),
			triangles: stat(list, "triangles"),
			shadow_triangles: stat(list, "shadow_triangles"),
			pipelines_set: stat(list, "pipelines_set"),
			gpu_ms: stat(list.filter(function (f) { return f.gpu_ms !== undefined; }), "gpu_ms"),
			gpu_passes_mean_ms: passMeans(list),
			buffer_bytes: stat(list, "buffer_bytes"),
			made: list.reduce(function (a, f) { return a + f.made; }, 0),
		};
	}

	async function run() {
		var canvas = document.getElementById("canvas");
		var plan = [["walk", null, null, walkS], ["tower", "Digit4", "4", segmentS], ["zebra", "Digit1", "1", segmentS], ["sunset", "Digit2", "2", segmentS], ["dusk", "Digit3", "3", segmentS]];
		var readyAt = now();
		for (var i = 0; i < plan.length; i++) {
			var p = plan[i];
			segment = p[0];
			if (p[1]) press(p[1], p[2]);
			await wait(p[3] * 1000);
			await post(p[0], { png: canvas.toDataURL("image/png") });
		}
		segment = "after";
		var engine = frames.filter(function (f) { return f.passes > 0; });
		var out = { ready_at_ms: readyAt, features: features, segments: {}, passes_by_segment: {}, made_after_ready: made, long_cpu: engine.slice().sort(function (a, b) { return b.cpu_ms - a.cpu_ms; }).slice(0, 4).map(function (f) { return { segment: f.segment, cpu_ms: f.cpu_ms, gap_ms: f.gap_ms, made: f.made }; }), lines: lines.slice(0, 60) };
		plan.forEach(function (p) {
			out.segments[p[0]] = summary(p[0]);
			var first = engine.filter(function (f) { return f.segment === p[0]; })[1];
			if (first) out.passes_by_segment[p[0]] = first.labels.join(",");
		});
		out.resources = performance.getEntriesByType("resource").map(function (r) { return { name: r.name.split("/").pop(), end: Math.round(r.responseEnd - t0), bytes: r.transferSize || r.encodedBodySize }; });
		await post("perf", out);
		await post("done", { lines: [] });
	}

	window.addEventListener("rocco:ready", function () { ready = true; run(); });
	["rocco:unsupported", "rocco:stopped"].forEach(function (name) {
		window.addEventListener(name, function (e) {
			lines.push(name + " " + JSON.stringify(e.detail || null));
			post("perf", { lines: lines }).then(function () { post("done", { lines: [] }); });
		});
	});
})();
