// Loaded before rocco.js by scripts/capture_frames.shale with probe=closeup,
// with a `?start=` in the query and `crop=X,Y,W,H` naming a part of the 960
// by 600 picture. Once the walk shows, it presses Space and, paused, saves
// the whole frame (at-<metres>.png) and that part enlarged four times
// (closeup-<metres>.png), for a close look at a small figure, such as the
// barkeep's face, without moving the walk's camera.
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
	function enlarged(png, crop) {
		return new Promise(function (done) {
			var image = new Image();
			image.onload = function () {
				var out = document.createElement("canvas");
				out.width = crop[2] * 4;
				out.height = crop[3] * 4;
				var g = out.getContext("2d");
				g.imageSmoothingQuality = "high";
				g.drawImage(image, crop[0], crop[1], crop[2], crop[3], 0, 0, out.width, out.height);
				done(out.toDataURL("image/png"));
			};
			image.src = png;
		});
	}
	window.addEventListener("walk:shown", async function () {
		var crop = (new URLSearchParams(window.location.search).get("crop") || "400,150,160,180").split(",").map(Number);
		press("Space", " ");
		await wait(4000);
		var at = String(Math.round(window.walkWalked())).padStart(3, "0");
		var png = await shot();
		await post("at-" + at, { png: png });
		await post("closeup-" + at, { png: await enlarged(png, crop) });
		await post("done", { lines: [] });
	});
})();
