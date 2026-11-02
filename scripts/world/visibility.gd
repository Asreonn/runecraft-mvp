extends RefCounted
## Exploration state of every tiled cell (map + apron), independent of how fog is drawn.
## States are persistent: UNEXPLORED → EXPLORED. VISIBLE is reserved for a later "currently seen" layer
## (light runes, probe sight) and is never stored in saves.
## Cells are Vector2i in map coordinates (y = north); the rect may start at negative coordinates (apron).

const UNEXPLORED := 0
const EXPLORED := 1
const VISIBLE := 2                       # reserved, not used yet
const CHUNK := 16
const FORMAT := 1

var rect := Rect2i()
var _cells := PackedByteArray()
var explored_count := 0
var _dirty: Dictionary = {}              # consumer name -> {Vector2i chunk: true} (fog, terrain, ...)
var revision := 0                         # bumps on every change (cheap change detection)


func setup(r: Rect2i) -> void:
	rect = r
	_cells = PackedByteArray()
	_cells.resize(r.size.x * r.size.y)
	_cells.fill(UNEXPLORED)
	explored_count = 0
	for who in _dirty:
		_dirty[who] = {}
	revision += 1


func has_cell(c: Vector2i) -> bool:
	return rect.has_point(c)


func _idx(c: Vector2i) -> int:
	return (c.y - rect.position.y) * rect.size.x + (c.x - rect.position.x)


func state(c: Vector2i) -> int:
	return _cells[_idx(c)] if rect.has_point(c) else UNEXPLORED


func is_explored(c: Vector2i) -> bool:
	return rect.has_point(c) and _cells[_idx(c)] >= EXPLORED


static func chunk_of(c: Vector2i) -> Vector2i:
	return Vector2i(floori(c.x / float(CHUNK)), floori(c.y / float(CHUNK)))


## Marks one cell explored. Returns true when it was new.
func explore(c: Vector2i) -> bool:
	if not rect.has_point(c):
		return false
	var i := _idx(c)
	if _cells[i] >= EXPLORED:
		return false
	_cells[i] = EXPLORED
	explored_count += 1
	var k := chunk_of(c)
	for who in _dirty:
		_dirty[who][k] = true
	revision += 1
	return true


## Explores every cell whose centre is within `radius` tiles of `center` (cell space, may be fractional).
## Returns the newly explored cells, nearest first (callers animate the reveal in that order).
func reveal_disk(center: Vector2, radius: float) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var r2 := radius * radius
	for y in range(floori(center.y - radius), ceili(center.y + radius) + 1):
		for x in range(floori(center.x - radius), ceili(center.x + radius) + 1):
			var c := Vector2i(x, y)
			if (Vector2(x, y) - center).length_squared() <= r2 and explore(c):
				out.append(c)
	out.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		var da := (Vector2(a) - center).length_squared()
		var db := (Vector2(b) - center).length_squared()
		return da < db if da != db else (a.y < b.y if a.y != b.y else a.x < b.x))
	return out


## Read-only idle check. Consumers register through take_dirty_chunks() during setup.
func has_dirty_chunks(who: String) -> bool:
	return _dirty.has(who) and not _dirty[who].is_empty()


## Every consumer (fog renderer, terrain renderer, ...) gets its own dirty set; the first call registers it.
func take_dirty_chunks(who := "fog") -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if not _dirty.has(who):
		_dirty[who] = {}
		return out
	if _dirty[who].is_empty():
		return out
	for k in _dirty[who]:
		out.append(k)
	_dirty[who].clear()
	return out


func chunks() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var a := chunk_of(rect.position)
	var b := chunk_of(rect.end - Vector2i.ONE)
	for y in range(a.y, b.y + 1):
		for x in range(a.x, b.x + 1):
			out.append(Vector2i(x, y))
	return out


func chunk_rect(k: Vector2i) -> Rect2i:
	return Rect2i(k * CHUNK, Vector2i(CHUNK, CHUNK)).intersection(rect)


## Number of explored 4-neighbours + 4 diagonals (0..8): used by the fog to thin out at the frontier.
func explored_neighbours(c: Vector2i) -> int:
	var n := 0
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			if (dx != 0 or dy != 0) and is_explored(c + Vector2i(dx, dy)):
				n += 1
	return n


# ------------------------------------------------------------------ persistence

## Run-length encoded explored mask: [rect x, y, w, h] + alternating run lengths starting with UNEXPLORED.
func serialize() -> Dictionary:
	var runs: Array = []
	var cur := 0
	var n := 0
	for v in _cells:
		var b := 1 if v >= EXPLORED else 0
		if b != cur:
			runs.append(n)
			cur = b
			n = 0
		n += 1
	runs.append(n)
	return {"format": FORMAT, "rect": [rect.position.x, rect.position.y, rect.size.x, rect.size.y], "runs": runs}


## Validates fully before changing anything. Returns false (state untouched) on any mismatch.
func deserialize(d: Variant) -> bool:
	if not d is Dictionary or int(d.get("format", -1)) != FORMAT:
		return false
	var r = d.get("rect")
	var runs = d.get("runs")
	if not r is Array or r.size() != 4 or not runs is Array:
		return false
	var want := Rect2i(int(r[0]), int(r[1]), int(r[2]), int(r[3]))
	if want != rect:
		return false
	var total := 0
	for x in runs:
		if not (x is int or x is float) or int(x) < 0 or float(x) != floorf(float(x)):
			return false
		total += int(x)
	if total != _cells.size():
		return false
	var cells := PackedByteArray()
	cells.resize(_cells.size())
	var i := 0
	var b := 0
	var count := 0
	for x in runs:
		for _k in int(x):
			cells[i] = b
			i += 1
		if b == 1:
			count += int(x)
		b = 1 - b
	_cells = cells
	explored_count = count
	for who in _dirty:
		for k in chunks():
			_dirty[who][k] = true
	revision += 1
	return true
