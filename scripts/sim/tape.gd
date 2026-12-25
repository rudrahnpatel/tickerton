class_name Tape
## Made-up price charts for lessons and Chart Runner.

static func shape(kind: String) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = {"up": 11, "down": 23, "range": 5}[kind]
	var out := []
	var p := 40.0
	for i in 62:
		var aim := 40.0
		match kind:
			"up": aim = 40.0 * exp(0.0085 * i) + 1.4 * sin(i * 0.42)
			"down": aim = 40.0 * exp(-0.0085 * i) + 1.4 * sin(i * 0.42)
			"range": aim = 40.0 + 3.1 * sin(i * 0.36)
		var o := p
		p = lerpf(p, aim, 0.55) * exp(rng.randfn(0.0, 0.006))
		out.append(_bar(rng, o, p, 0.006))
	return out


## Trends that last a while, broken by chop. Following a trend has a small edge.
static func market(rng: RandomNumberGenerator, n: int) -> Array:
	var out := []
	var p := rng.randf_range(20.0, 90.0)
	var drift := 0.0
	var left := 0
	var vol := rng.randf_range(0.013, 0.021)
	for i in n:
		if left <= 0:
			left = rng.randi_range(9, 26)
			drift = [0.009, 0.006, -0.008, -0.005, 0.0][rng.randi() % 5]
		left -= 1
		var o := p * exp(rng.randfn(0.0, vol * 0.2))
		p *= exp(drift + rng.randfn(0.0, vol))
		out.append(_bar(rng, o, p, vol * 0.5))
	return out


static func _bar(rng: RandomNumberGenerator, o: float, c: float, wick: float) -> Dictionary:
	return {"o": o, "c": c, "h": maxf(o, c) * exp(absf(rng.randfn(0.0, wick))), "l": minf(o, c) * exp(-absf(rng.randfn(0.0, wick)))}
