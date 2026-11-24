// Loaded before rocco.js by scripts/capture_frames.shale with probe=chapters.
// Once the walk shows, it presses each chapter key in turn (B, Z, K, A, R, O) and
// saves a frame of each with the chapter key drawn over it; then presses B
// and lets the walk pass the Zebra and ducks start by itself, and saves
// another; then presses C and saves one with the key hidden. It posts what
// the key marked at each, and the programs line.
//
// A canvas's own frame leaves out the page's HTML, so each frame is the
// canvas's picture with the chapter key laid over it where the page puts it:
// the key's elements, cloned with their computed styles, drawn by the
// browser as an SVG foreignObject into a 2D canvas over the frame.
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
		var list = document.getElementById("chapters");
		var note = { walked: Math.round(window.walkWalked()), key: window.walkChapter() };
		if (list.style.display === "block") {
			var box = canvas.getBoundingClientRect(), at = list.getBoundingClientRect();
			var scale = canvas.width / box.width;
			var svg = '<svg xmlns="http://www.w3.org/2000/svg" width="' + Math.ceil(at.width) + '" height="' + Math.ceil(at.height) + '"><foreignObject width="100%" height="100%">' +
				new XMLSerializer().serializeToString(styled(list)) + "</foreignObject></svg>";
			var key = await image("data:image/svg+xml;charset=utf-8," + encodeURIComponent(svg));
			g.drawImage(key, (at.left - box.left) * scale, (at.top - box.top) * scale, at.width * scale, at.height * scale);
		}
		var png;
		try { png = out.toDataURL("image/png"); } catch (error) { note.error = String(error); png = picture.src; }
		await post(name, Object.assign({ png: png }, note));
		return note;
	}
	window.addEventListener("walk:shown", async function () {
		var notes = {};
		await wait(1500);
		var keys = [["KeyB", "b", "begin"], ["KeyZ", "z", "zebra"], ["KeyK", "k", "kangaroo"], ["KeyA", "a", "approach"], ["KeyR", "r", "roost"], ["KeyO", "o", "order"]];
		for (var i = 0; i < keys.length; i++) {
			press(keys[i][0], keys[i][1]);
			await wait(4000);
			notes[keys[i][2]] = await shot("chapter-" + keys[i][2]);
		}
		// From the start, walk on past the Zebra and ducks start unaided.
		press("KeyB", "b");
		var began = performance.now();
		while (window.walkWalked() < CHAPTERS[1].at + 2 && performance.now() - began < 90000) await wait(500);
		await wait(1000);
		notes.passed = await shot("chapter-passed-zebra");
		press("KeyC", "c");
		await wait(2000);
		notes.hidden = await shot("chapter-hidden");
		await post("done", { notes: notes, programs: window.walkProgramsLine(), lines: [] });
	});
})();
