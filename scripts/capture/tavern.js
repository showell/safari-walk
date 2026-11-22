// Loaded before rocco.js by scripts/capture_frames.shale with probe=tavern,
// usually with query=start=<metres> to begin the walk there. Once the walk
// shows, it saves a frame (view), then 24 frames in a row (seq-01 to
// seq-24: on a slow box each is a quarter second of the walk's clock, so
// they catch the sign's misfiring E and, at times, its stutter).
(function () {
	function wait(ms) { return new Promise(function (done) { setTimeout(done, ms); }); }
	function post(name, body) { return fetch("/capture/" + name, { method: "POST", body: JSON.stringify(body) }); }
	function shot() {
		return new Promise(function (done) {
			requestAnimationFrame(function () { done(document.getElementById("canvas").toDataURL("image/png")); });
		});
	}
	window.addEventListener("walk:shown", async function () {
		await wait(1500);
		await post("view", { png: await shot() });
		var frames = [];
		for (var i = 0; i < 24; i++) frames.push(await shot());
		for (var j = 0; j < frames.length; j++) await post("seq-" + (j < 9 ? "0" : "") + (j + 1), { png: frames[j] });
		await post("done", { lines: [] });
	});
})();
