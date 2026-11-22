// Loaded before rocco.js by scripts/capture_frames.shale. When the game is
// ready it presses 4, 1, 2 and 3 in turn (the near mast, the zebra's crossing,
// sunset, dusk), lets each settle, times the frames, and posts two frames of
// each as PNGs, 2.5 seconds apart so the aviation lamps show both on and off,
// with their timings. Last it presses F and posts what the frame-rate readout
// says, with the page's console lines, to the capture server.
(function () {
	var lines = [];
	["error", "warn", "log"].forEach(function (kind) {
		var original = console[kind];
		console[kind] = function () {
			lines.push(kind[0].toUpperCase() + " " + Array.from(arguments).map(String).join(" ").slice(0, 400));
			original.apply(console, arguments);
		};
	});
	window.addEventListener("error", function (e) { lines.push("X " + e.message); });

	function press(code, key) {
		var init = { code: code, key: key, bubbles: true, cancelable: true };
		window.dispatchEvent(new KeyboardEvent("keydown", init));
		setTimeout(function () { window.dispatchEvent(new KeyboardEvent("keyup", init)); }, 120);
	}

	function wait(ms) { return new Promise(function (done) { setTimeout(done, ms); }); }

	// The time between animation frames over `ms` milliseconds.
	function frameTimes(ms) {
		return new Promise(function (done) {
			var times = [];
			var start = performance.now();
			var last = start;
			function tick(now) {
				times.push(now - last);
				last = now;
				if (now - start < ms) requestAnimationFrame(tick); else done(times.slice(1));
			}
			requestAnimationFrame(tick);
		});
	}

	function summary(times) {
		var sorted = times.slice().sort(function (a, b) { return a - b; });
		var sum = times.reduce(function (a, b) { return a + b; }, 0);
		return {
			frames: times.length,
			mean_ms: times.length ? sum / times.length : 0,
			p50_ms: sorted[Math.floor(sorted.length * 0.5)] || 0,
			p95_ms: sorted[Math.floor(sorted.length * 0.95)] || 0,
		};
	}

	function post(name, body) {
		return fetch("/capture/" + name, { method: "POST", body: JSON.stringify(body) });
	}

	async function run() {
		var moments = [["tower", "Digit4", "4"], ["zebra", "Digit1", "1"], ["sunset", "Digit2", "2"], ["dusk", "Digit3", "3"]];
		var canvas = document.getElementById("canvas");
		for (var i = 0; i < moments.length; i++) {
			var m = moments[i];
			press(m[1], m[2]);
			await wait(3000);
			var timing = summary(await frameTimes(6000));
			await post(m[0] + "-a", { timing: timing, png: canvas.toDataURL("image/png") });
			await wait(2500);
			await post(m[0] + "-b", { timing: timing, png: canvas.toDataURL("image/png") });
		}
		press("KeyF", "f");
		await wait(9000);
		var readout = document.getElementById("rate").textContent;
		await post("done", { readout: readout, lines: lines.slice(0, 80) });
	}

	// The page holds the walk at its start until the frames come steadily,
	// then sends walk:shown.
	window.addEventListener("walk:shown", function () { setTimeout(run, 2000); });
	["rocco:unsupported", "rocco:stopped"].forEach(function (name) {
		window.addEventListener(name, function (e) {
			lines.push(name + " " + JSON.stringify(e.detail || null));
			post("done", { lines: lines });
		});
	});
})();
