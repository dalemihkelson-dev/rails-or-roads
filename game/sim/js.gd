class_name JS
## Helpers that reproduce JavaScript number/string behaviour exactly, so the
## Godot simulation gives the same results as the browser version for a seed.

const M32 := 0xFFFFFFFF


static func u32(x: int) -> int:
	return x & M32


static func i32(x: int) -> int:
	x &= M32
	return x - 0x100000000 if x >= 0x80000000 else x


## Math.imul: 32-bit integer multiply with wrap-around.
static func imul(a: int, b: int) -> int:
	a &= M32
	b &= M32
	var ah = (a >> 16) & 0xFFFF
	var al = a & 0xFFFF
	var bh = (b >> 16) & 0xFFFF
	var bl = b & 0xFFFF
	return i32(al * bl + (((ah * bl + al * bh) & 0xFFFF) << 16))


## FNV-1a hash over the string's characters (same as the browser game).
static func hash_str(s: String) -> int:
	var h = i32(2166136261)
	for k in s.length():
		h = i32(h ^ s.unicode_at(k))
		h = imul(h, 16777619)
	return u32(h)


## Number/string to text the way JavaScript's String(x) does for our keys.
static func jstr(v) -> String:
	if v is float:
		if is_finite(v) and v == floor(v) and absf(v) < 1e21:
			return str(int(v))
		return str(v)
	return str(v)


## Seeded generator: R(seed, 'name', year) in the browser game.
static func R(parts: Array) -> Rng:
	var keys = PackedStringArray()
	for p in parts:
		keys.append(jstr(p))
	return Rng.new(hash_str("|".join(keys)))


static func poisson(mean: float, r: Rng) -> int:
	var L = exp(-mean)
	var k = 0
	var p = 1.0
	while true:
		k += 1
		p *= r.n()
		if not (p > L and k < 200):
			break
	return k - 1


static func clampf_js(v: float, a: float, b: float) -> float:
	return maxf(a, minf(b, v))


## Math.round (halves go up, also for negatives).
static func jround(x: float) -> int:
	return int(floor(x + 0.5))


## Number(x.toFixed(n)) as a float.
static func fixed(x: float, n: int) -> float:
	return fixed_str(x, n).to_float()


## x.toFixed(n) as text.
static func fixed_str(x: float, n: int) -> String:
	var neg = x < 0.0
	var m = int(pow(10, n))
	var r = int(floor(absf(x) * m + 0.5))
	var ip = r / m
	var fp = r % m
	var s = str(ip)
	if n > 0:
		s += "." + str(fp).pad_zeros(n)
	if neg and r != 0:
		s = "-" + s
	return s


## Stable sort (JavaScript's Array.sort is stable). cmp(a, b) returns a number:
## negative keeps a first.
static func sort_by(arr: Array, cmp: Callable) -> Array:
	var a = arr.duplicate()
	var n = a.size()
	if n < 2:
		return a
	var tmp = a.duplicate()
	var width = 1
	while width < n:
		var i = 0
		while i < n:
			var mid = mini(i + width, n)
			var hi = mini(i + 2 * width, n)
			var l = i
			var r = mid
			var k = i
			while l < mid and r < hi:
				if float(cmp.call(a[l], a[r])) <= 0.0:
					tmp[k] = a[l]
					l += 1
				else:
					tmp[k] = a[r]
					r += 1
				k += 1
			while l < mid:
				tmp[k] = a[l]
				l += 1
				k += 1
			while r < hi:
				tmp[k] = a[r]
				r += 1
				k += 1
			i += 2 * width
		var sw = a
		a = tmp
		tmp = sw
		width *= 2
	return a


static func asum(a: Array) -> float:
	var s = 0.0
	for v in a:
		s += v
	return s


## Sum of an object's values in insertion order (JS sum()).
static func dsum(d: Dictionary) -> float:
	var s = 0.0
	for k in d:
		s += d[k]
	return s


static func amax(a: Array) -> float:
	var m = -INF
	for v in a:
		if v > m:
			m = v
	return m


static func amin(a: Array) -> float:
	var m = INF
	for v in a:
		if v < m:
			m = v
	return m


static func filled(n: int, v) -> Array:
	var a = []
	a.resize(n)
	a.fill(v)
	return a


static func deep(v):
	if v is Dictionary or v is Array:
		return v.duplicate(true)
	return v


## Date helpers for holidays: month (0-11), date (1-31), weekday (0 = Sunday)
## of "new Date(y, 0, 1 + day)".
static func date_of(y: int, day: int) -> Dictionary:
	var unix = Time.get_unix_time_from_datetime_dict({"year": y, "month": 1, "day": 1, "hour": 12, "minute": 0, "second": 0})
	unix += day * 86400
	var d = Time.get_datetime_dict_from_unix_time(unix)
	return {"m": int(d.month) - 1, "dt": int(d.day), "wd": int(d.weekday)}


class Rng:
	extends RefCounted
	var a: int

	func _init(seed_u32: int) -> void:
		a = i32(seed_u32)

	static func u32(x: int) -> int:
		return x & 0xFFFFFFFF

	static func i32(x: int) -> int:
		x &= 0xFFFFFFFF
		return x - 0x100000000 if x >= 0x80000000 else x

	static func imul(a: int, b: int) -> int:
		a &= 0xFFFFFFFF
		b &= 0xFFFFFFFF
		var ah = (a >> 16) & 0xFFFF
		var al = a & 0xFFFF
		var bh = (b >> 16) & 0xFFFF
		var bl = b & 0xFFFF
		return i32(al * bl + (((ah * bl + al * bh) & 0xFFFF) << 16))

	## Next number in [0, 1), identical to the browser game's mulberry32.
	func n() -> float:
		a = i32(a + 0x6D2B79F5)
		var t = imul(a ^ (u32(a) >> 15), 1 | a)
		t = i32(i32(t + imul(t ^ (u32(t) >> 7), 61 | t)) ^ t)
		return float(u32(t ^ (u32(t) >> 14))) / 4294967296.0


## JavaScript truthiness (null, false, 0, NaN and "" are false).
static func truthy(v) -> bool:
	match typeof(v):
		TYPE_NIL: return false
		TYPE_BOOL: return v
		TYPE_INT: return v != 0
		TYPE_FLOAT: return v != 0.0 and not is_nan(v)
		TYPE_STRING, TYPE_STRING_NAME: return v != ""
	return true
