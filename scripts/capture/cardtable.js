// Loaded before rocco.js by scripts/capture_frames.shale with probe=cardtable,
// with a `?start=` in the query that puts the walker in the Roost. Once the
// walk shows, it presses Space and saves a frame of the room from where the
// walk stands (at-<metres>.png); then presses Space, walks 15 s and posts the
// interior line (game/web/index.html), so a run gives the room's draws a
// frame as well as the picture.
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
		press("Space", " ");
		await wait(4000);
		var walked = window.walkWalked();
		await post("at-" + String(Math.round(walked)).padStart(3, "0"), { png: await shot() });
		press("Space", " ");
		await wait(15000);
		await post("lines", { walked: Math.round(walked), interior: window.walkInteriorLine(), programs: window.walkProgramsLine() });
		await post("done", { lines: [] });
	});
})();
