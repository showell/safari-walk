// Loaded before rocco.js by scripts/capture_frames.shale with probe=readout.
// It presses F two seconds after the game is ready, then records what the
// frame readout says every second for twelve seconds, with the gaps between
// animation frames over the same time, so the readout can be checked
// against them. It posts done.json with both.
(function () {
	function wait(ms) { return new Promise(function (done) { setTimeout(done, ms); }); }
	function post(name, body) { return fetch("/capture/" + name, { method: "POST", body: JSON.stringify(body) }); }
	async function run() {
		await wait(2000);
		var init = { code: "KeyF", key: "f", bubbles: true, cancelable: true };
		window.dispatchEvent(new KeyboardEvent("keydown", init));
		window.dispatchEvent(new KeyboardEvent("keyup", init));
		var start = performance.now(), last = start, gaps = [];
		function tick(now) {
			gaps.push(Math.round(now - last));
			last = now;
			if (now - start < 12000) requestAnimationFrame(tick);
		}
		requestAnimationFrame(tick);
		var readouts = [];
		for (var i = 0; i < 12; i++) {
			await wait(1000);
			readouts.push(Math.round(performance.now() - start) + ": " + document.getElementById("rate").textContent);
		}
		await post("done", { gaps: gaps, readouts: readouts });
	}
	window.addEventListener("rocco:ready", run);
})();
