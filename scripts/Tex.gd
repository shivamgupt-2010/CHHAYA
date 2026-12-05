extends RefCounted
# Procedural texture library.
# Every surface in CHHAYA is generated here at load time: albedo, normal, roughness.
# No image files, no external assets.

const S := 256

static var _cache: Dictionary = {}


# ------------------------------------------------------------------ noise

static func _hash(x: int, y: int, s: int) -> float:
	var h: int = x * 374761393 + y * 668265263 + s * 1442695041
	h = (h ^ (h >> 13)) * 1274126177
	h = h ^ (h >> 16)
	return float(h & 65535) / 65535.0


static func _vnoise(x: float, y: float, period: int, seed: int) -> float:
	var xi: int = int(floor(x))
	var yi: int = int(floor(y))
	var fx: float = x - float(xi)
	var fy: float = y - float(yi)
	var sx: float = fx * fx * (3.0 - 2.0 * fx)
	var sy: float = fy * fy * (3.0 - 2.0 * fy)
	var x0: int = posmod(xi, period)
	var x1: int = posmod(xi + 1, period)
	var y0: int = posmod(yi, period)
	var y1: int = posmod(yi + 1, period)
	var a: float = _hash(x0, y0, seed)
	var b: float = _hash(x1, y0, seed)
	var c: float = _hash(x0, y1, seed)
	var dd: float = _hash(x1, y1, seed)
	var top: float = lerpf(a, b, sx)
	var bot: float = lerpf(c, dd, sx)
	return lerpf(top, bot, sy)


static func _fbm(u: float, v: float, freq: int, oct: int, seed: int) -> float:
	var sum: float = 0.0
	var amp: float = 0.5
	var f: int = freq
	var norm: float = 0.0
	for i in range(oct):
		sum += _vnoise(u * float(f), v * float(f), f, seed + i * 131) * amp
		norm += amp
		amp *= 0.5
		f *= 2
	return sum / norm


# ------------------------------------------------------------------ assembly

static func _finish(a: Image, h: PackedFloat32Array, r: PackedFloat32Array, strength: float) -> Dictionary:
	var n := Image.create_empty(S, S, false, Image.FORMAT_RGB8)
	var ri := Image.create_empty(S, S, false, Image.FORMAT_RGB8)
	for y in range(S):
		for x in range(S):
			var i: int = y * S + x
			var xl: int = (x - 1 + S) % S
			var xr: int = (x + 1) % S
			var yu: int = (y - 1 + S) % S
			var yd: int = (y + 1) % S
			var dx: float = (h[y * S + xr] - h[y * S + xl]) * strength
			var dy: float = (h[yd * S + x] - h[yu * S + x]) * strength
			var nx: float = -dx
			var ny: float = -dy
			var nz: float = 1.0
			var il: float = 1.0 / sqrt(nx * nx + ny * ny + nz * nz)
			n.set_pixel(x, y, Color(nx * il * 0.5 + 0.5, ny * il * 0.5 + 0.5, nz * il * 0.5 + 0.5))
			var rv: float = clampf(r[i], 0.0, 1.0)
			ri.set_pixel(x, y, Color(rv, rv, rv))
	var out: Dictionary = {
		"a": ImageTexture.create_from_image(a),
		"n": ImageTexture.create_from_image(n),
		"r": ImageTexture.create_from_image(ri),
	}
	return out


# ------------------------------------------------------------------ stone

static func stone_wall() -> Dictionary:
	if _cache.has("stone_wall"):
		return _cache["stone_wall"] as Dictionary
	var a := Image.create_empty(S, S, false, Image.FORMAT_RGB8)
	var h := PackedFloat32Array()
	var r := PackedFloat32Array()
	h.resize(S * S)
	r.resize(S * S)
	var cols: int = 4
	var rows: int = 8
	var cw: float = float(S) / float(cols)
	var ch: float = float(S) / float(rows)
	for y in range(S):
		for x in range(S):
			var i: int = y * S + x
			var bx: int = int(float(x) / cw)
			var by: int = int(float(y) / ch)
			var fx: float = float(x) - float(bx) * cw
			var fy: float = float(y) - float(by) * ch
			var edge: float = minf(minf(fx, cw - fx), minf(fy, ch - fy))
			var mortar: bool = edge < 2.2
			var jit: float = 0.82 + 0.34 * _hash(bx, by, 17)
			var n: float = _fbm(float(x) / float(S), float(y) / float(S), 8, 4, 5)
			var grit: float = _fbm(float(x) / float(S), float(y) / float(S), 64, 2, 9)
			var v: float = 0.300 * jit + (n - 0.5) * 0.085 + (grit - 0.5) * 0.040
			if mortar:
				v *= 0.52
			var col := Color(v * 1.10, v * 1.00, v * 0.86)
			a.set_pixel(x, y, col)
			h[i] = 0.28 if mortar else 0.82 + (grit - 0.5) * 0.25
			r[i] = 0.95 if mortar else 0.80 + (n - 0.5) * 0.16
	var out: Dictionary = _finish(a, h, r, 2.0)
	_cache["stone_wall"] = out
	return out


static func stone_floor() -> Dictionary:
	if _cache.has("stone_floor"):
		return _cache["stone_floor"] as Dictionary
	var a := Image.create_empty(S, S, false, Image.FORMAT_RGB8)
	var h := PackedFloat32Array()
	var r := PackedFloat32Array()
	h.resize(S * S)
	r.resize(S * S)
	var cols: int = 3
	var rows: int = 3
	var cw: float = float(S) / float(cols)
	var ch: float = float(S) / float(rows)
	for y in range(S):
		for x in range(S):
			var i: int = y * S + x
			var bx: int = int(float(x) / cw)
			var by: int = int(float(y) / ch)
			var fx: float = float(x) - float(bx) * cw
			var fy: float = float(y) - float(by) * ch
			var edge: float = minf(minf(fx, cw - fx), minf(fy, ch - fy))
			var joint: bool = edge < 2.6
			var jit: float = 0.66 + 0.62 * _hash(bx, by, 43)
			var n: float = _fbm(float(x) / float(S), float(y) / float(S), 6, 4, 15)
			var stain: float = _fbm(float(x) / float(S), float(y) / float(S), 3, 3, 81)
			var crack: float = absf(_fbm(float(x) / float(S), float(y) / float(S), 4, 4, 33) * 2.0 - 1.0)
			var v: float = 0.285 * jit + (n - 0.5) * 0.085
			v *= 0.72 + 0.38 * stain
			if joint:
				v *= 0.66
			if crack < 0.004:
				v *= 0.86
			a.set_pixel(x, y, Color(v * 1.08, v * 1.0, v * 0.88))
			h[i] = 0.45 if joint else 0.82
			r[i] = 0.95 if joint else 0.88 + (n - 0.5) * 0.10
	var out: Dictionary = _finish(a, h, r, 1.6)
	_cache["stone_floor"] = out
	return out


# ------------------------------------------------------------------ plaster

static func plaster() -> Dictionary:
	if _cache.has("plaster"):
		return _cache["plaster"] as Dictionary
	var a := Image.create_empty(S, S, false, Image.FORMAT_RGB8)
	var h := PackedFloat32Array()
	var r := PackedFloat32Array()
	h.resize(S * S)
	r.resize(S * S)
	for y in range(S):
		for x in range(S):
			var i: int = y * S + x
			var u: float = float(x) / float(S)
			var v: float = float(y) / float(S)
			var n: float = _fbm(u, v, 5, 5, 23)
			var fine: float = _fbm(u, v, 48, 2, 47)
			var crack: float = 1.0
			var stain: float = _fbm(u, v, 2, 3, 71)
			var base: float = 0.46 + (n - 0.5) * 0.10 + (fine - 0.5) * 0.045
			base *= 0.92 + 0.12 * stain
			if crack < 0.030:
				base *= 0.78
			var col := Color(base * 1.10, base * 1.02, base * 0.88)
			a.set_pixel(x, y, col)
			h[i] = 0.55 if crack < 0.030 else 0.75 + (fine - 0.5) * 0.2
			r[i] = 0.93 if crack < 0.030 else 0.86 + (n - 0.5) * 0.1
	var out: Dictionary = _finish(a, h, r, 1.3)
	_cache["plaster"] = out
	return out


# ------------------------------------------------------------------ wood

static func wood() -> Dictionary:
	if _cache.has("wood"):
		return _cache["wood"] as Dictionary
	var a := Image.create_empty(S, S, false, Image.FORMAT_RGB8)
	var h := PackedFloat32Array()
	var r := PackedFloat32Array()
	h.resize(S * S)
	r.resize(S * S)
	for y in range(S):
		for x in range(S):
			var i: int = y * S + x
			var u: float = float(x) / float(S)
			var v: float = float(y) / float(S)
			var warp: float = _fbm(u, v, 4, 3, 91)
			var grain: float = sin((u * 26.0 + warp * 5.0) * TAU) * 0.5 + 0.5
			var fine: float = _fbm(u, v, 32, 2, 97)
			var base: float = 0.115 + grain * 0.045 + (fine - 0.5) * 0.02
			var col := Color(base * 1.30, base * 0.95, base * 0.62)
			a.set_pixel(x, y, col)
			h[i] = 0.7 + grain * 0.12
			r[i] = 0.58 + (1.0 - grain) * 0.14
	var out: Dictionary = _finish(a, h, r, 1.5)
	_cache["wood"] = out
	return out


# ------------------------------------------------------------------ iron

static func iron() -> Dictionary:
	if _cache.has("iron"):
		return _cache["iron"] as Dictionary
	var a := Image.create_empty(S, S, false, Image.FORMAT_RGB8)
	var h := PackedFloat32Array()
	var r := PackedFloat32Array()
	h.resize(S * S)
	r.resize(S * S)
	for y in range(S):
		for x in range(S):
			var i: int = y * S + x
			var u: float = float(x) / float(S)
			var v: float = float(y) / float(S)
			var n: float = _fbm(u, v, 12, 4, 111)
			var rust: float = _fbm(u, v, 3, 4, 113)
			var base: float = 0.14 + (n - 0.5) * 0.09 + rust * 0.06
			var col := Color(base * 1.22, base * 1.05, base * 0.92)
			a.set_pixel(x, y, col)
			h[i] = 0.6 + (n - 0.5) * 0.3
			r[i] = 0.45 + (1.0 - n) * 0.3
	var out: Dictionary = _finish(a, h, r, 1.2)
	_cache["iron"] = out
	return out


# ------------------------------------------------------------------ cloth

static func cloth() -> Dictionary:
	if _cache.has("cloth"):
		return _cache["cloth"] as Dictionary
	var a := Image.create_empty(S, S, false, Image.FORMAT_RGB8)
	var h := PackedFloat32Array()
	var r := PackedFloat32Array()
	h.resize(S * S)
	r.resize(S * S)
	for y in range(S):
		for x in range(S):
			var i: int = y * S + x
			var weave: float = sin(float(x) * 3.1) * sin(float(y) * 3.1) * 0.5 + 0.5
			var n: float = _fbm(float(x) / float(S), float(y) / float(S), 16, 3, 131)
			var base: float = 0.94 + (n - 0.5) * 0.06 + (weave - 0.5) * 0.035
			a.set_pixel(x, y, Color(base, base, base))
			h[i] = 0.6 + weave * 0.2 + (n - 0.5) * 0.15
			r[i] = 0.95
	var out: Dictionary = _finish(a, h, r, 1.0)
	_cache["cloth"] = out
	return out


# ------------------------------------------------------------------ light shaft

static func shaft() -> ImageTexture:
	if _cache.has("shaft"):
		return _cache["shaft"] as ImageTexture
	var w: int = 128
	var hgt: int = 256
	var img := Image.create_empty(w, hgt, false, Image.FORMAT_RGBA8)
	for y in range(hgt):
		for x in range(w):
			var u: float = float(x) / float(w - 1)
			var v: float = float(y) / float(hgt - 1)
			var across: float = 1.0 - absf(u * 2.0 - 1.0)
			across = pow(across, 2.2)
			var along: float = pow(1.0 - v, 1.6)
			var n: float = _fbm(u * 0.5, v * 0.5, 8, 3, 151)
			var a: float = across * along * (0.55 + 0.45 * n) * 0.34
			img.set_pixel(x, y, Color(1.0, 0.88, 0.70, a))
	var t := ImageTexture.create_from_image(img)
	_cache["shaft"] = t
	return t
