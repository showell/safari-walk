// Loaded before rocco.js by scripts/capture_frames.shale with probe=resize.
// Two seconds after the first frame it narrows the canvas to 860 CSS pixels
// and sends the window a resize event, as a browser bar opening over the page
// would. The page answers a pixel ratio that keeps the drawing 960 by 600, so
// the canvas keeps its pixels and only the ratio changes. It posts the page's
// first console report, whose render targets line says what the engine made
// again, then done.json.
(function () {
	var reports = [];
	var original = console.log;
	console.log = function () {
		var text = Array.from(arguments).map(String).join(" ");
		if (text.indexOf("Safari Walk frame report") === 0) reports.push(text);
		original.apply(console, arguments);
	};
	function wait(ms) { return new Promise(function (done) { setTimeout(done, ms); }); }
	function post(name, body) { return fetch("/capture/" + name, { method: "POST", body: JSON.stringify(body) }); }
	async function run() {
		await wait(2000);
		var canvas = document.getElementById("canvas");
		canvas.style.maxWidth = "860px";
		window.dispatchEvent(new Event("resize"));
		var start = performance.now();
		while (reports.length === 0 && performance.now() - start < 150000) await wait(1000);
		await post("report", { report: reports[0] || "no report in 150 s", errors: errors, load: { first_frame: walkLoad.first_frame, shown: walkLoad.shown, settle: walkLoad.settle, fits: walkLoad.fits, window_resized: walkLoad.window_resized } });
		await post("done", { canvas: canvas.width + "x" + canvas.height, lines: [] });
	}
	var errors = [];
	window.addEventListener("error", function (event) { errors.push(String(event.message) + " at " + event.filename + ":" + event.lineno); });
	window.addEventListener("rocco:ready", run);
})();
