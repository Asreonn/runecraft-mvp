extends RefCounted
## Presentation clock only: no RNG, gameplay clock, pitch, yaw or zoom changes.
const DURATION := 0.24
const MAX_VIEW_FRACTION := 0.0025
const COOLDOWN := 0.35
var enabled := true:
	set(value):
		enabled = value
		if not value: clear()
var strength := 0.0
var age := DURATION
var cooldown := 0.0

func clear() -> void:
	strength = 0.0
	age = DURATION
	cooldown = 0.0

func request(amount: float) -> void:
	if not enabled or cooldown > 0.0 or not is_finite(amount) or amount <= 0.0: return
	strength = clampf(amount, 0.0, 1.0)
	age = 0.0
	cooldown = COOLDOWN

func step(dt: float) -> void:
	if not is_finite(dt) or dt <= 0.0: return
	age = minf(DURATION, age + dt)
	cooldown = maxf(0.0, cooldown - dt)
	if age >= DURATION: strength = 0.0

func offset() -> Vector2:
	if not enabled or strength == 0.0: return Vector2.ZERO
	var envelope := pow(1.0 - age / DURATION, 2.0) * strength * MAX_VIEW_FRACTION
	return Vector2(sin(age * 93.0), sin(age * 117.0 + 0.7)) * envelope * 0.70710678
