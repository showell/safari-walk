// Loaded before rocco.js by scripts/capture_frames.shale with probe=pause.
// Once the walk shows, it presses Space and saves a frame (paused); presses R
// while paused and saves the Roost's first frame (paused-chapter); then
// presses Space again and saves a frame (walking). Each frame has the page's
// chapter key and paused notice laid over it where they show, and its note
// says what the page knew: where it reckons the walk is, and whether the game
// said it was paused and the notice was up (window.walkPaused).
//
// A canvas's own frame leaves out the page's HTML, so each frame is the
// canvas's picture with those elements, cloned with their computed styles,
// drawn by the browser as an SVG foreignObject into a 2D canvas over it.
(function () {
	function wait(ms) { return new Promise(function (done) { setTimeout(done, ms); }); }
	function post(name, body) { return fetch("/capture/" + name, { method: "POST", body: JSON.stringify(body) }); }
	function press(code, key) {
		var init = { code: code, key: key, bubbles: true, cancelable: true };
		window.dispatchEvent(new KeyboardEvent("keydown", init));
		setTimeout(function () { window.dispatchEvent(new KeyboardEvent("keyup", init)); }, 120);
	}
	// A copy of `node` whose every element carries its computed style inline.
	function styled(node) {
		var copy = node.cloneNode(true);
		var from = [node].concat(Array.from(node.querySelectorAll("*")));
		var to = [copy].concat(Array.from(copy.querySelectorAll("*")));
		from.forEach(function (el, i) {
			var cs = getComputedStyle(el), text = "";
			for (var j = 0; j < cs.length; j++) text += cs[j] + ":" + cs.getPropertyValue(cs[j]) + ";";
			to[i].setAttribute("style", text);
		});
		copy.style.position = "static";
		copy.style.transform = "none";
		return copy;
	}
	function image(src) {
		return new Promise(function (done, fail) { var img = new Image(); img.onload = function () { done(img); }; img.onerror = fail; img.src = src; });
	}
	function frame() {
		return new Promise(function (done) {
			requestAnimationFrame(function () { done(document.getElementById("canvas").toDataURL("image/png")); });
		});
	}
	async function shot(name) {
		var canvas = document.getElementById("canvas");
		var picture = await image(await frame());
		var out = document.createElement("canvas");
		out.width = canvas.width;
		out.height = canvas.height;
		var g = out.getContext("2d");
		g.drawImage(picture, 0, 0);
		var note = { walked: Math.round(window.walkWalked()), paused: window.walkPaused(), key: window.walkChapter() };
		var ids = ["chapters", "paused"];
		for (var i = 0; i < ids.length; i++) {
			var el = document.getElementById(ids[i]);
			if (el.style.display !== "block") continue;
			var box = canvas.getBoundingClientRect(), at = el.getBoundingClientRect();
			var scale = canvas.width / box.width;
			var svg = '<svg xmlns="http://www.w3.org/2000/svg" width="' + Math.ceil(at.width) + '" height="' + Math.ceil(at.height) + '"><foreignObject width="100%" height="100%">' +
				new XMLSerializer().serializeToString(styled(el)) + "</foreignObject></svg>";
			var layer = await image("data:image/svg+xml;charset=utf-8," + encodeURIComponent(svg));
			g.drawImage(layer, (at.left - box.left) * scale, (at.top - box.top) * scale, at.width * scale, at.height * scale);
		}
		var png;
		try { png = out.toDataURL("image/png"); } catch (error) { note.error = String(error); png = picture.src; }
		await post(name, Object.assign({ png: png }, note));
		return note;
	}
	window.addEventListener("walk:shown", async function () {
		var notes = {};
		await wait(5000);
		press("Space", " ");
		await wait(4000);
		notes.paused = await shot("paused");
		press("KeyR", "r");
		await wait(4000);
		notes.paused_chapter = await shot("paused-chapter");
		press("Space", " ");
		await wait(1500);
		notes.walking = await shot("walking");
		await post("done", { notes: notes, lines: [] });
	});
})();
