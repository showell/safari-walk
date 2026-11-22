// Loaded before rocco.js by scripts/capture_frames.shale with probe=kangaroo.
// Once the walk shows, it presses 6 (the kangaroo bounding toward the road),
// saves eight frames in a row (hop-1 to hop-8: on a slow box each is a
// quarter second of the walk, so they step through its hops), then a frame
// every 1.5 seconds for 36 seconds (at-01 to at-24), which on a slow box
// covers the approach, the sit and look, and the bound away.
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
		press("Digit6", "6");
		await wait(1500);
		var hops = [];
		for (var i = 0; i < 8; i++) hops.push(await shot());
		for (var j = 0; j < hops.length; j++) await post("hop-" + (j + 1), { png: hops[j] });
		for (var k = 1; k <= 24; k++) {
			await wait(1500);
			await post("at-" + (k < 10 ? "0" + k : k), { png: await shot() });
		}
		await post("done", { lines: [] });
	});
})();
