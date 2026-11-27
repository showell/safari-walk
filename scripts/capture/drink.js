// Loaded before rocco.js by scripts/capture_frames.shale with probe=drink,
// with a `?start=` in the query a moment before the beer lands on the
// counter (start=591; Drink.roc's drink runs from 591.8 m to the walker's
// turn from the bar at 645.6 m) and `until=` the metres to stop at (650).
// Once the walk shows, it walks on and saves every frame it draws
// (drink-<tenths of a metre>.png), each up to a quarter second of the walk
// on a slow box (`slow=2` in the query halves that), so the step up to the
// bar, the hand, the lift, the gulp, the set-down and the step back can be
// looked at frame by frame. Then done.
(function () {
	function wait(ms) { return new Promise(function (done) { setTimeout(done, ms); }); }
	function post(name, body) { return fetch("/capture/" + name, { method: "POST", body: JSON.stringify(body) }); }
	function grab() {
		return new Promise(function (done) {
			requestAnimationFrame(function () {
				done({ frame: document.getElementById("canvas").toDataURL("image/png"), walked: window.walkWalked() });
			});
		});
	}
	window.addEventListener("walk:shown", async function () {
		var until = Number(new URLSearchParams(window.location.search).get("until") || "650");
		await wait(300);
		var places = [];
		for (var i = 0; i < 160; i++) {
			var shot = await grab();
			if (shot.walked > until) break;
			places.push(+shot.walked.toFixed(1));
			await post("drink-" + String(Math.round(shot.walked * 10)).padStart(5, "0"), { png: shot.frame });
		}
		await post("drink", { walked: places });
		await post("done", { lines: [] });
	});
})();
