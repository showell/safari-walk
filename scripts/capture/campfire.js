// Loaded before rocco.js by scripts/capture_frames.shale with probe=campfire,
// with a `?start=` in the query up the road from the robots' campfire (the
// fire is at 286 m; start=240 is the Campfire chapter, W) and best with
// `trace=1` (the game's own place and clock, `game: at <walked> <seconds>`,
// logged each frame) and a `slow=` (Switches.roc) so a slow box's frames fall
// close together. `marks=` in the query is a list of metres walked, `|` apart
// (240|262|280 unset); as the walk passes each, the probe saves that frame,
// named by the metres and the walk's clock (m262-s04.1.png), and where that
// clock stands in the crew's round of the evening (CampCrew.roc: the drinker
// drinks 0.9 to 2.4 s into each 9.5 s round, the laugher laughs 5.6 to 8.8,
// and the stoker stokes the fire every 7.2 s, its blow landing 0.75 s into
// each stoke's cycle and the levered logs dropping at 1.9 s). `pause=1` presses Space at the
// first frame after the walk shows and saves one frame, then posts done: a
// still for a frame-by-frame comparison of two builds or two queries.
// `crop=X,Y,W,H` (a part of the 960 by 600 picture) saves that part of each
// frame enlarged three times beside it (`-crop`), for a close look at the
// crew, as closeup.js does.
(function () {
	function wait(ms) { return new Promise(function (done) { setTimeout(done, ms); }); }
	function post(name, body) { return fetch("/capture/" + name, { method: "POST", body: JSON.stringify(body) }); }
	function press(code, key) {
		var init = { code: code, key: key, bubbles: true, cancelable: true };
		window.dispatchEvent(new KeyboardEvent("keydown", init));
		setTimeout(function () { window.dispatchEvent(new KeyboardEvent("keyup", init)); }, 120);
	}
	var query = new URLSearchParams(location.search);
	var start = parseFloat(query.get("start") || "0");
	var marks = (query.get("marks") || "240|262|280").split("|").map(Number);
	var traced = null;
	var error = console.error;
	console.error = function () {
		var text = Array.prototype.join.call(arguments, " ");
		var m = /game: at (\S+) (\S+)/.exec(text);
		if (m) traced = { walked: parseFloat(m[1]), seconds: parseFloat(m[2]) };
		return error.apply(console, arguments);
	};
	function place() { return traced || { walked: window.walkWalked(), seconds: (window.walkWalked() - start) / 6.4 }; }
	function shot() {
		return new Promise(function (done) {
			requestAnimationFrame(function () { done({ png: document.getElementById("canvas").toDataURL("image/png"), at: place() }); });
		});
	}
	var crop = query.get("crop") ? query.get("crop").split(",").map(Number) : null;
	function enlarged(png) {
		return new Promise(function (done) {
			var image = new Image();
			image.onload = function () {
				var out = document.createElement("canvas");
				out.width = crop[2] * 3;
				out.height = crop[3] * 3;
				var g = out.getContext("2d");
				g.imageSmoothingQuality = "high";
				g.drawImage(image, crop[0], crop[1], crop[2], crop[3], 0, 0, out.width, out.height);
				done(out.toDataURL("image/png"));
			};
			image.src = png;
		});
	}
	async function save(label, png) {
		await post(label, { png: png });
		if (crop) await post(label + "-crop", { png: await enlarged(png) });
	}
	function round(seconds) {
		var into = seconds - 9.5 * Math.floor(seconds / 9.5);
		var doing = into >= 0.9 && into < 2.4 ? "drinking" : into >= 5.6 && into < 8.8 ? "laughing" : into < 3.2 ? "bottle moving" : "talking or resting";
		var stoke = (seconds + 1.0) - 7.2 * Math.floor((seconds + 1.0) / 7.2);
		var stoking = stoke < 1.25 ? "winding up" : stoke < 1.75 ? "driving in" : stoke < 2.9 ? "levering" : stoke < 4.2 ? "drawing back" : "resting";
		return { into_round: +into.toFixed(2), crew: doing, into_stoke: +stoke.toFixed(2), stoker: stoking };
	}
	function name(at) { return "m" + String(Math.round(at.walked)).padStart(3, "0") + "-s" + at.seconds.toFixed(1).padStart(4, "0"); }
	window.addEventListener("walk:shown", async function () {
		var notes = [];
		if (query.get("pause") === "1") {
			press("Space", " ");
			await wait(4000);
			var still = await shot();
			await save("still-" + name(still.at), still.png);
			notes.push(Object.assign({ walked: still.at.walked, seconds: still.at.seconds }, round(still.at.seconds)));
			await post("campfire", { start: start, frames: notes });
			await post("done", { lines: [] });
			return;
		}
		var next = 0;
		var began = performance.now();
		while (next < marks.length && performance.now() - began < 400000) {
			var s = await shot();
			while (next < marks.length && s.at.walked >= marks[next]) {
				await save(name(s.at), s.png);
				notes.push(Object.assign({ mark: marks[next], walked: +s.at.walked.toFixed(2), seconds: +s.at.seconds.toFixed(2) }, round(s.at.seconds)));
				next++;
			}
		}
		await post("campfire", { start: start, frames: notes });
		await post("done", { lines: [] });
	});
})();
