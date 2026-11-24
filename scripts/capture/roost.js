// Loaded before rocco.js by scripts/capture_frames.shale with probe=roost.
// Once the walk shows, it presses 7 (the Roost's doors, on foot), then saves
// a frame every 6 s, each named by where the page reckons the walk is
// (at-<metres>.png), until the walker has stood a while at the bar (770 m)
// or 230 s pass. Then it posts the programs line and the interior line
// (game/web/index.html), so one run shows the walk-in and what it costs.
(function () {
	function wait(ms) { return new Promise(function (done) { setTimeout(done, ms); }); }
	function post(name, body) { return fetch("/capture/" + name, { method: "POST", body: JSON.stringify(body) }); }
	function press(code, key) {
		var init = { code: code, key: key, bubbles: true, cancelable: true };
		window.dispatchEvent(new KeyboardEvent("keydown", init));
		setTimeout(function () { window.dispatchEvent(new KeyboardEvent("keyup", init)); }, 120);
	}
	function shot() {
		return new Promise(function (done) {
			requestAnimationFrame(function () { done(document.getElementById("canvas").toDataURL("image/png")); });
		});
	}
	window.addEventListener("walk:shown", async function () {
		await wait(1500);
		press("Digit7", "7");
		await wait(1500);
		var began = performance.now();
		while (performance.now() - began < 230000) {
			var walked = window.walkWalked();
			await post("at-" + String(Math.round(walked)).padStart(3, "0"), { png: await shot() });
			if (walked > 770) break;
			await wait(6000);
		}
		await post("lines", { programs: window.walkProgramsLine(), interior: window.walkInteriorLine() });
		await post("done", { lines: [] });
	});
})();
