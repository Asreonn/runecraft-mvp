extends RefCounted
## ID-only migrations shared by recipe parsing, run saves and account data.

static func slot(migrations: Dictionary, rune_id: String, id: String) -> String:
	return str(migrations.get(rune_id, {}).get(id, id))


static func slots(ids: Dictionary, aliases: Dictionary) -> bool:
	var changed := false
	for old in aliases:
		if not ids.has(old):
			continue
		var new: String = aliases[old]
		if ids.has(new):
			if not ids[new] is Array or not ids[old] is Array:
				continue # The domain validator must reject malformed entries.
			ids[new].append_array(ids[old])
		else:
			ids[new] = ids[old]
		ids.erase(old)
		changed = true
	return changed


static func node(n: Dictionary, migrations: Dictionary) -> bool:
	var aliases: Dictionary = migrations.get(str(n.get("rune", "")), {})
	if aliases.is_empty():
		return false
	var changed := false
	if n.get("pick") is String and aliases.has(n.pick):
		n.pick = aliases[n.pick]
		changed = true
	if n.get("grafts") is Dictionary:
		changed = slots(n.grafts, aliases) or changed
	return changed


## Save containers are JSON-shaped. Run validation resolves aliases before this migration.
## An ancestry guard lets direct restore() callers pass malformed, cyclic Variants safely.
static func saved(root: Variant, migrations: Dictionary) -> bool:
	if migrations.is_empty():
		return false
	var stack: Array = [[root, false]]
	var ancestors: Array = []
	var changed := false
	while not stack.is_empty():
		var frame: Array = stack.pop_back()
		var value = frame[0]
		if frame[1]:
			ancestors.pop_back()
			continue
		if not (value is Dictionary or value is Array) or ancestors.any(func(parent): return is_same(parent, value)):
			continue
		ancestors.append(value)
		stack.append([value, true])
		if value is Dictionary:
			if value.get("rune") is String and value.has("grade") and value.get("grafts") is Dictionary:
				changed = node(value, migrations) or changed
			if value.get("base") is Dictionary and value.get("pending") is Dictionary:
				var base: Dictionary = value.base
				changed = slots(value.pending, migrations.get(str(base.get("rune", "")), {})) or changed
			for child in value.values():
				stack.append([child, false])
		else:
			for child in value:
				stack.append([child, false])
	return changed
