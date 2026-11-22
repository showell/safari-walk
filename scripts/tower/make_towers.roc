## Writes the walk's two broadcast towers as glTF binaries, from a few
## numbers each: a guyed mast (RadioMast) and a tapering self-supporting
## tower (RadioTower). Each is a steel lattice of triangular cross-section,
## its legs, horizontals and diagonals boxes, painted in seven red and white
## bands, with guy wires to ground anchors, dish and panel antennas, and
## aviation lamps at the top and down the legs.
##
## It runs on Shale's Roc platform, which writes text only, so each GLB is
## written as hex (`<out>/<name>.hex`); scripts/make_towers.shale turns the
## hex into game/assets/meshes/<name>.glb and checks the committed ones.
##
## Each mesh has four materials, in this order, so the game can name a slot
## by its index: 0 red paint, 1 white paint, 2 grey steel, 3 lamp glass.
## budget: arena_bytes=1000000000
app [main!] { pf: platform "../platform/main.roc" }

import pf.Shale

main! : {} => {}
main! = |{}| {
	out = Shale.arg!("out", "build/towers")
	Shale.mkdir!(out)
	for spec in [mast, tower] {
		faces = tower_faces(spec)
		parts = [0, 1, 2, 3].map(|material| part_of(faces, material))
		triangles = parts.fold(0, |sum, part| sum + part.indices.len() // 3)
		bytes = glb(spec.name, parts)
		Shale.write!("${out}/${spec.name}.hex", hex(bytes))
		Shale.print!("${spec.name}: ${triangles.to_str()} triangles, ${bytes.len().to_str()} bytes")
	}
}

Vec3 : { x : F32, y : F32, z : F32 }

## One flat polygon of the mesh, its corners counter-clockwise seen from
## outside, and its material's index. A side of a lattice member or a guy
## also knows the member's centre line and half its width, which the game's
## Lattice shader reads to draw a member thinner than a pixel a pixel wide.
Face : { corners : List(Vec3), material : U64, member : [Solid, Member({ from : Vec3, to : Vec3, half : F32 })] }

## One material's triangles: positions, normals and tangents, three floats
## a vertex for the first two and four for the tangents.
##
## A member's vertex carries, as its tangent, the unit direction from the
## member's centre line out to the vertex, and half the member's width as
## its fourth number: the engine keeps the direction's length only as 1,
## and a square member's corner lies half a width times the square root of
## two from its centre line. Any other vertex's tangent is (1, 0, 0, 0): no
## member, drawn as it is.
Part : { positions : List(F32), normals : List(F32), tangents : List(F32), indices : List(U64) }

## What sets a tower's shape, in metres. Fractions are of `height`.
Spec : {
	name : Str,
	height : F32,
	## The face width at the foot, and from `taper_until` up.
	base_width : F32,
	top_width : F32,
	taper_until : F32,
	section : F32,
	leg_base : F32,
	leg_top : F32,
	brace : F32,
	## Two diagonals a face a section, or one zigzag.
	x_bracing : Bool,
	guy_levels : List(F32),
	anchor_radius : F32,
	lamp_levels : List(F32),
	whip : F32,
	dishes : List({ at : F32, face : U64, radius : F32 }),
	panel_levels : List(F32),
}

## A 90 m guyed mast of constant 1.6 m faces, held by three levels of guys.
mast : Spec
mast = {
	name: "RadioMast",
	height: 90.0,
	base_width: 1.6,
	top_width: 1.6,
	taper_until: 1.0,
	section: 3.0,
	leg_base: 0.14,
	leg_top: 0.14,
	brace: 0.07,
	x_bracing: Bool.False,
	guy_levels: [0.3, 0.62, 0.94],
	anchor_radius: 45.0,
	lamp_levels: [0.25, 0.5, 0.75],
	whip: 5.0,
	dishes: [{ at: 0.45, face: 1, radius: 1.1 }],
	panel_levels: [0.82],
}

## A 60 m self-supporting tower, 9 m faces at the foot tapering to 2 m, with
## X bracing and microwave dishes.
tower : Spec
tower = {
	name: "RadioTower",
	height: 60.0,
	base_width: 9.0,
	top_width: 2.0,
	taper_until: 0.72,
	section: 3.0,
	leg_base: 0.4,
	leg_top: 0.18,
	brace: 0.1,
	x_bracing: Bool.True,
	guy_levels: [],
	anchor_radius: 0.0,
	lamp_levels: [0.5],
	whip: 4.0,
	dishes: [{ at: 0.62, face: 0, radius: 1.4 }, { at: 0.7, face: 2, radius: 1.2 }, { at: 0.55, face: 1, radius: 1.0 }],
	panel_levels: [0.9],
}

red : U64
red = 0

white : U64
white = 1

grey : U64
grey = 2

lamp : U64
lamp = 3

## Every face of the tower.
tower_faces : Spec -> List(Face)
tower_faces = |spec| {
	height = spec.height
	count = F32.max(1.0, height / spec.section).to_u64_wrap()
	rise = height / count.to_f32()
	var $faces = []
	for i in upto(count) {
		low = i.to_f32() * rise
		high = low + rise
		middle = (low + high) / 2.0
		for k in upto(3) {
			next = (k + 1) % 3
			$faces = $faces.concat(member(leg(spec, k, low), leg(spec, k, high), leg_size(spec, middle), band(spec, middle)))
			$faces = $faces.concat(member(leg(spec, k, low), leg(spec, next, low), spec.brace, band(spec, low)))
			$faces = $faces.concat(member(leg(spec, k, low), leg(spec, next, high), spec.brace, band(spec, middle)))
			if spec.x_bracing {
				$faces = $faces.concat(member(leg(spec, next, low), leg(spec, k, high), spec.brace, band(spec, middle)))
			}
			if i + 1 == count {
				$faces = $faces.concat(member(leg(spec, k, high), leg(spec, next, high), spec.brace, band(spec, high)))
			}
		}
	}
	top = { x: 0.0, y: height, z: 0.0 }
	tip = { x: 0.0, y: height + spec.whip, z: 0.0 }
	$faces = $faces.concat(member(top, tip, 0.16, red))
	$faces = $faces.concat(block(add(tip, { x: 0.0, y: 0.35, z: 0.0 }), { x: 0.7, y: 0.7, z: 0.7 }, lamp))
	for level in spec.lamp_levels {
		for k in upto(3) {
			at = leg(spec, k, level * height)
			$faces = $faces.concat(block(add(at, scale(outward(at), 0.4)), { x: 0.55, y: 0.55, z: 0.55 }, lamp))
		}
	}
	for level in spec.guy_levels {
		for k in upto(3) {
			$faces = $faces.concat(member(leg(spec, k, level * height), anchor(spec, k), guy_width, grey))
		}
	}
	if !(spec.guy_levels.is_empty()) {
		for k in upto(3) {
			$faces = $faces.concat(block(add(anchor(spec, k), { x: 0.0, y: 0.0, z: 0.0 }), { x: 1.6, y: 0.9, z: 1.6 }, grey))
		}
	}
	for level in spec.panel_levels {
		for k in upto(3) {
			{ centre, out, along } = face_frame(spec, k, level * height)
			$faces = $faces.concat(slab(add(centre, scale(out, 0.45)), { along, up: { x: 0.0, y: 1.0, z: 0.0 }, out }, { x: 0.45, y: 2.4, z: 0.16 }, white))
			$faces = $faces.concat(member(centre, add(centre, scale(out, 0.4)), 0.06, grey))
		}
	}
	for dish in spec.dishes {
		$faces = $faces.concat(dish_faces(spec, dish))
	}
	$faces
}

## A leg's centre at height `y`. The legs stand at 0, 120 and 240 degrees
## around the y axis, from +x toward -z.
leg : Spec, U64, F32 -> Vec3
leg = |spec, k, y| {
	radius = width_at(spec, y) / 1.7320508
	angle = k.to_f32() * 2.0943951
	{ x: radius * angle.cos(), y, z: -(radius * angle.sin()) }
}

width_at : Spec, F32 -> F32
width_at = |spec, y| {
	until = spec.taper_until * spec.height
	if y >= until {
		spec.top_width
	} else {
		spec.base_width + (spec.top_width - spec.base_width) * y / until
	}
}

leg_size : Spec, F32 -> F32
leg_size = |spec, y| spec.leg_base + (spec.leg_top - spec.leg_base) * y / spec.height

## Seven bands from the foot to the top, red at both ends.
band : Spec, F32 -> U64
band = |spec, y| {
	index = U64.min(6, F32.max(0.0, 7.0 * y / spec.height).to_u64_wrap())
	if index % 2 == 0 { red } else { white }
}

## A guy's anchor on the ground, out along leg `k`'s direction.
anchor : Spec, U64 -> Vec3
anchor = |spec, k| {
	angle = k.to_f32() * 2.0943951
	{ x: spec.anchor_radius * angle.cos(), y: 0.2, z: -(spec.anchor_radius * angle.sin()) }
}

## The middle of face `k` (between legs k and k + 1) at height `y`, the
## horizontal direction out of it, and the direction along it.
face_frame : Spec, U64, F32 -> { centre : Vec3, out : Vec3, along : Vec3 }
face_frame = |spec, k, y| {
	a = leg(spec, k, y)
	b = leg(spec, (k + 1) % 3, y)
	centre = scale(add(a, b), 0.5)
	{ centre, out: outward(centre), along: normalize(minus(b, a)) }
}

## The horizontal unit direction from the tower's axis through `p`.
outward : Vec3 -> Vec3
outward = |p| normalize({ x: p.x, y: 0.0, z: p.z })

## A parabolic dish facing out of a face, on a strut, with a feed arm.
dish_faces : Spec, { at : F32, face : U64, radius : F32 } -> List(Face)
dish_faces = |spec, { at, face, radius }| {
	{ centre: on_face, out, along } = face_frame(spec, face, at * spec.height)
	up = { x: 0.0, y: 1.0, z: 0.0 }
	centre = add(on_face, scale(out, 0.5 + 0.6 * radius))
	front = add(centre, scale(out, -0.3 * radius))
	back = add(centre, scale(out, -0.55 * radius))
	rim = upto(16).map(
		|j| {
			angle = j.to_f32() * 0.39269908
			add(centre, add(scale(along, radius * angle.cos()), scale(up, radius * angle.sin())))
		},
	)
	var $faces = []
	for j in upto(16) {
		here = rim.get(j) ?? centre
		next = rim.get((j + 1) % 16) ?? centre
		$faces = $faces.append(facing([front, here, next], out, grey))
		$faces = $faces.append(facing([back, next, here], scale(out, -1.0), grey))
	}
	$faces
	.concat(member(on_face, back, 0.12, grey))
	.concat(member(front, add(centre, scale(out, 0.55 * radius)), 0.05, grey))
}

## A square member from `a` to `b`, `size` across: its four sides.
member : Vec3, Vec3, F32, U64 -> List(Face)
member = |a, b, size, material| {
	along = normalize(minus(b, a))
	helper = if along.y.abs() < 0.9 { { x: 0.0, y: 1.0, z: 0.0 } } else { { x: 1.0, y: 0.0, z: 0.0 } }
	u = scale(normalize(cross(along, helper)), size / 2.0)
	v = scale(normalize(cross(along, u)), size / 2.0)
	side = |s, t| { ..facing([add(add(a, s), neg(t)), add(add(a, s), t), add(add(b, s), t), add(add(b, s), neg(t))], s, material), member: Member({ from: a, to: b, half: size / 2.0 }) }
	[side(u, v), side(neg(u), v), side(v, u), side(neg(v), u)]
}

## An upright box with all six sides.
block : Vec3, Vec3, U64 -> List(Face)
block = |centre, size, material| slab(centre, { along: { x: 1.0, y: 0.0, z: 0.0 }, up: { x: 0.0, y: 1.0, z: 0.0 }, out: { x: 0.0, y: 0.0, z: 1.0 } }, size, material)

## A box on three unit axes, `size` along each: all six sides.
slab : Vec3, { along : Vec3, up : Vec3, out : Vec3 }, Vec3, U64 -> List(Face)
slab = |centre, { along, up, out }, size, material| {
	ax = scale(along, size.x / 2.0)
	ay = scale(up, size.y / 2.0)
	az = scale(out, size.z / 2.0)
	side = |n, s, t| {
		c = add(centre, n)
		facing([add(add(c, neg(s)), neg(t)), add(add(c, s), neg(t)), add(add(c, s), t), add(add(c, neg(s)), t)], n, material)
	}
	[side(ax, ay, az), side(neg(ax), ay, az), side(ay, ax, az), side(neg(ay), ax, az), side(az, ax, ay), side(neg(az), ax, ay)]
}

## A face whose corners turn counter-clockwise seen from `toward`.
facing : List(Vec3), Vec3, U64 -> Face
facing = |corners, toward, material| {
	if dot(normal_of(corners), toward) < 0.0 {
		{ corners: corners.fold([], |reversed, corner| [corner].concat(reversed)), material, member: Solid }
	} else {
		{ corners, material, member: Solid }
	}
}

normal_of : List(Vec3) -> Vec3
normal_of = |corners| {
	origin = { x: 0.0, y: 0.0, z: 0.0 }
	a = corners.get(0) ?? origin
	b = corners.get(1) ?? origin
	c = corners.get(2) ?? origin
	normalize(cross(minus(b, a), minus(c, a)))
}

## One material's faces as flat-shaded triangles, each face a fan.
part_of : List(Face), U64 -> Part
part_of = |faces, material| {
	var $positions = []
	var $normals = []
	var $tangents = []
	var $indices = []
	var $base = 0
	for face in faces {
		if face.material == material {
			n = normal_of(face.corners)
			corners = face.corners.len()
			for p in face.corners {
				$positions = $positions.concat([p.x, p.y, p.z])
				$normals = $normals.concat([n.x, n.y, n.z])
				$tangents = $tangents.concat(member_tangent(face.member, p))
			}
			for i in upto(corners - 2) {
				$indices = $indices.concat([$base, $base + i + 1, $base + i + 2])
			}
			$base = $base + corners
		}
	}
	{ positions: $positions, normals: $normals, tangents: $tangents, indices: $indices }
}

## A vertex's tangent (Part): out from its member's centre line, and the
## member's half width; (1, 0, 0, 0) off any member.
member_tangent : [Solid, Member({ from : Vec3, to : Vec3, half : F32 })], Vec3 -> List(F32)
member_tangent = |kind, p| match kind {
	Solid => [1.0, 0.0, 0.0, 0.0]
	Member({ from, to, half }) => {
		along = normalize(minus(to, from))
		out = normalize(minus(minus(p, from), scale(along, dot(minus(p, from), along))))
		[out.x, out.y, out.z, half]
	}
}

## The GLB: its header, the JSON chunk and the binary chunk. Each part gets
## four buffer views (positions, normals, tangents, 16-bit indices), each
## padded to four bytes.
glb : Str, List(Part) -> List(U8)
glb = |name, parts| {
	var $bin = []
	var $views = []
	var $accessors = []
	var $primitives = []
	var $material = 0
	for part in parts {
		vertices = part.positions.len() // 3
		first = $accessors.len()
		position_at = $bin.len()
		$bin = $bin.concat(floats(part.positions))
		normal_at = $bin.len()
		$bin = $bin.concat(floats(part.normals))
		tangent_at = $bin.len()
		$bin = $bin.concat(floats(part.tangents))
		index_at = $bin.len()
		$bin = pad(
			$bin.concat(part.indices.fold([], |bytes, i| bytes.concat(le(i, 2)))),
			0,
		)
		$views = $views
		.append(view(position_at, normal_at - position_at))
		.append(view(normal_at, tangent_at - normal_at))
		.append(view(tangent_at, index_at - tangent_at))
		.append(view(index_at, part.indices.len() * 2))
		{ low, high } = bounds(part.positions)
		$accessors = $accessors
		.append("{\"bufferView\":${first.to_str()},\"componentType\":5126,\"count\":${vertices.to_str()},\"type\":\"VEC3\",\"min\":${low},\"max\":${high}}")
		.append("{\"bufferView\":${(first + 1).to_str()},\"componentType\":5126,\"count\":${vertices.to_str()},\"type\":\"VEC3\"}")
		.append("{\"bufferView\":${(first + 2).to_str()},\"componentType\":5126,\"count\":${vertices.to_str()},\"type\":\"VEC4\"}")
		.append("{\"bufferView\":${(first + 3).to_str()},\"componentType\":5123,\"count\":${part.indices.len().to_str()},\"type\":\"SCALAR\"}")
		$primitives = $primitives.append("{\"attributes\":{\"POSITION\":${first.to_str()},\"NORMAL\":${(first + 1).to_str()},\"TANGENT\":${(first + 2).to_str()}},\"indices\":${(first + 3).to_str()},\"material\":${$material.to_str()}}")
		$material = $material + 1
	}
	materials = [
		"{\"name\":\"Red paint\",\"pbrMetallicRoughness\":{\"baseColorFactor\":[0.62,0.05,0.03,1],\"metallicFactor\":0.2,\"roughnessFactor\":0.6}}",
		"{\"name\":\"White paint\",\"pbrMetallicRoughness\":{\"baseColorFactor\":[0.82,0.82,0.8,1],\"metallicFactor\":0.2,\"roughnessFactor\":0.6}}",
		"{\"name\":\"Grey steel\",\"pbrMetallicRoughness\":{\"baseColorFactor\":[0.5,0.51,0.52,1],\"metallicFactor\":0.7,\"roughnessFactor\":0.45}}",
		"{\"name\":\"Lamp glass\",\"pbrMetallicRoughness\":{\"baseColorFactor\":[0.35,0.02,0.02,1],\"metallicFactor\":0,\"roughnessFactor\":0.3}}",
	]
	json = Str.join_with(
		[
			"{\"asset\":{\"version\":\"2.0\",\"generator\":\"safari-walk scripts/tower/make_towers.roc\"}",
			"\"scene\":0,\"scenes\":[{\"nodes\":[0]}]",
			"\"nodes\":[{\"mesh\":0,\"name\":\"${name}\"}]",
			"\"meshes\":[{\"name\":\"${name}\",\"primitives\":[${Str.join_with($primitives, ",")}]}]",
			"\"materials\":[${Str.join_with(materials, ",")}]",
			"\"accessors\":[${Str.join_with($accessors, ",")}]",
			"\"bufferViews\":[${Str.join_with($views, ",")}]",
			"\"buffers\":[{\"byteLength\":${$bin.len().to_str()}}]}",
		],
		",",
	)
	json_chunk = pad(json.to_utf8(), 32)
	total = 12 + 8 + json_chunk.len() + 8 + $bin.len()
	[0x67, 0x6C, 0x54, 0x46]
	.concat(le(2, 4))
	.concat(le(total, 4))
	.concat(le(json_chunk.len(), 4))
	.concat([0x4A, 0x53, 0x4F, 0x4E])
	.concat(json_chunk)
	.concat(le($bin.len(), 4))
	.concat([0x42, 0x49, 0x4E, 0x00])
	.concat($bin)
}

view : U64, U64 -> Str
view = |offset, length| "{\"buffer\":0,\"byteOffset\":${offset.to_str()},\"byteLength\":${length.to_str()}}"

## The least and the most of each axis, as JSON arrays.
bounds : List(F32) -> { low : Str, high : Str }
bounds = |positions| {
	axis = |offset| {
		var $low = 1.0e9
		var $high = -1.0e9
		var $index = 0
		for value in positions {
			if $index % 3 == offset {
				$low = F32.min($low, value)
				$high = F32.max($high, value)
			}
			$index = $index + 1
		}
		{ low: $low, high: $high }
	}
	axes = [axis(0), axis(1), axis(2)]
	{ low: "[${Str.join_with(axes.map(|a| a.low.to_str()), ",")}]", high: "[${Str.join_with(axes.map(|a| a.high.to_str()), ",")}]" }
}

floats : List(F32) -> List(U8)
floats = |values| values.fold([], |bytes, value| bytes.concat(le(F32.to_bits(value).to_u64(), 4)))

## `n` as `width` little-endian bytes.
le : U64, U64 -> List(U8)
le = |n, width| upto(width).map(|i| ((n // power(256, i)) % 256).to_u8_wrap())

power : U64, U64 -> U64
power = |base, exponent| if exponent == 0 { 1 } else { base * power(base, exponent - 1) }

## `bytes` padded with `fill` to a multiple of four.
pad : List(U8), U8 -> List(U8)
pad = |bytes, fill| bytes.concat(List.repeat(fill, (4 - bytes.len() % 4) % 4))

hex : List(U8) -> Str
hex = |bytes| {
	digits = "0123456789abcdef".to_utf8()
	var $out = []
	var $column = 0
	for byte in bytes {
		$out = $out.append(digits.get((byte // 16).to_u64()) ?? 48).append(digits.get((byte % 16).to_u64()) ?? 48)
		$column = $column + 1
		if $column == 32 {
			$out = $out.append(10)
			$column = 0
		}
	}
	Str.from_utf8_lossy($out.append(10))
}

## A guy wire's width in metres. A far guy is thinner than a pixel; the
## game's Lattice shader draws it a pixel wide and as faint as it is thin.
guy_width : F32
guy_width = 0.06

## 0 up to `n - 1`.
upto : U64 -> List(U64)
upto = |n| if n == 0 { [] } else { upto(n - 1).append(n - 1) }

add : Vec3, Vec3 -> Vec3
add = |a, b| { x: a.x + b.x, y: a.y + b.y, z: a.z + b.z }

minus : Vec3, Vec3 -> Vec3
minus = |a, b| { x: a.x - b.x, y: a.y - b.y, z: a.z - b.z }

neg : Vec3 -> Vec3
neg = |a| { x: -a.x, y: -a.y, z: -a.z }

scale : Vec3, F32 -> Vec3
scale = |a, s| { x: a.x * s, y: a.y * s, z: a.z * s }

dot : Vec3, Vec3 -> F32
dot = |a, b| a.x * b.x + a.y * b.y + a.z * b.z

cross : Vec3, Vec3 -> Vec3
cross = |a, b| { x: a.y * b.z - a.z * b.y, y: a.z * b.x - a.x * b.z, z: a.x * b.y - a.y * b.x }

normalize : Vec3 -> Vec3
normalize = |a| {
	length = dot(a, a).sqrt()
	if length > 0.0 { scale(a, 1.0 / length) } else { a }
}

expect le(258, 2) == [2, 1]

expect pad([1, 2, 3, 4, 5], 0).len() == 8

expect band(mast, 0.0) == red and band(mast, 15.0) == white and band(mast, 90.0) == red

expect tower_faces(mast).len() > 1000
