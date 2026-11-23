// Loaded before rocco.js by scripts/capture_frames.shale with probe=programs.
// Five seconds after the first frame it posts the page's programs line (the
// pipelines and shader modules made by the first frame, by group), saves
// that frame, and posts done.json, so each URL switch's counts are quick to
// check.
(function () {
	function wait(ms) { return new Promise(function (done) { setTimeout(done, ms); }); }
	function post(name, body) { return fetch("/capture/" + name, { method: "POST", body: JSON.stringify(body) }); }
	async function run() {
		await wait(5000);
		var line = window.walkProgramsLine();
		var png = await new Promise(function (done) {
			requestAnimationFrame(function () { done(document.getElementById("canvas").toDataURL("image/png")); });
		});
		await post("first", { png: png });
		await post("programs", { query: location.search || "(no switches)", line: line });
		await post("done", { lines: [] });
	}
	window.addEventListener("rocco:ready", run);
})();
