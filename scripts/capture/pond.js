// Loaded before rocco.js by scripts/capture_frames.shale with probe=pond.
// Once the walk shows, it presses 5 (the first zebra crossing in front of
// the duck pond) and F, saves frames as the walk goes on from there (2, 6
// and 10 seconds later), then presses 1 (44 m, the pond close on the right)
// and saves two more and, 12 s on, one as the walk nears the pond; then
// presses 3 (dusk, far past the pond) for one more. Last it posts what the
// frame readout said over the pond view: the GPU's time by pass, to compare
// with ?pond=0.
(function () {
	function wait(ms) { return new Promise(function (done) { setTimeout(done, ms); }); }
	function post(name, body) { return fetch("/capture/" + name, { method: "POST", body: JSON.stringify(body) }); }
	function press(code, key) {
		var init = { code: code, key: key, bubbles: true, cancelable: true };
		window.dispatchEvent(new KeyboardEvent("keydown", init));
		setTimeout(function () { window.dispatchEvent(new KeyboardEvent("keyup", init)); }, 120);
	}
	function shot(name) {
		return new Promise(function (done) {
			requestAnimationFrame(function () {
				post(name, { png: document.getElementById("canvas").toDataURL("image/png") }).then(done);
			});
		});
	}
	window.addEventListener("walk:shown", async function () {
		await wait(1500);
		press("Digit5", "5");
		press("KeyF", "f");
		await wait(2000);
		await shot("shared-a");
		await wait(4000);
		await shot("shared-b");
		var readout = document.getElementById("rate").textContent;
		await wait(4000);
		await shot("shared-c");
		press("Digit1", "1");
		await wait(3000);
		await shot("close-a");
		await wait(4000);
		await shot("close-b");
		await wait(12000);
		await shot("near");
		press("Digit3", "3");
		await wait(3000);
		await shot("dusk");
		await post("done", { readout: readout, lines: [] });
	});
})();
