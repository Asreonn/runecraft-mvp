extends RefCounted
## Single BBCode decorator for every tooltip/caption. Longest aliases win, whole Unicode words only;
## existing BBCode tags and links are preserved so callers may safely decorate twice.
const S := preload("res://ui/style.gd")
const T := preload("res://ui/i18n.gd")
static var data: Dictionary = {}
static var _patterns: Dictionary = {}
static var _aliases: Dictionary = {}

static func glossary() -> Dictionary:
	if data.is_empty():
		data = JSON.parse_string(FileAccess.get_file_as_string("res://data/keywords_v1.json"))
	return data.keywords

static func color(id: String) -> String:
	var entry: Dictionary = glossary()[id]
	return S.FAMILY_TINT[entry.family].to_html(false) if entry.family != null else str(entry.color).trim_prefix("#")

static func _escape(s: String) -> String:
	var out := ""
	for c in s:
		out += "\\" + c if c in "\\.^$|?*+()[]{}" else c
	return out

static func _fold(text: String, lang: String) -> String:
	# PCRE caseless matching does not map Turkish dotted I; preserve character offsets explicitly.
	return (text.replace("İ", "i").replace("I", "ı") if lang == "tr" else text).to_lower()

static func _pattern(lang: String) -> RegEx:
	if not _patterns.has(lang):
		var aliases := {}
		for id in glossary():
			for alias in glossary()[id][lang].aliases:
				aliases[_fold(str(alias), lang)] = id
		var keys: Array = aliases.keys()
		keys.sort_custom(func(a, b): return a.length() > b.length() if a.length() != b.length() else a < b)
		var escaped: Array[String] = []
		for alias in keys:
			escaped.append(_escape(alias))
		var re := RegEx.new()
		re.compile("(?i)(?<![\\p{L}\\p{N}_])(?:" + "|".join(escaped) + ")(?![\\p{L}\\p{N}_])|[0-9]+(?:[.,][0-9]+)?")
		_patterns[lang] = re
		_aliases[lang] = aliases
	return _patterns[lang]

static func format(text: String, language := "") -> String:
	var lang: String = language if language in ["en", "tr"] else (T.lang if T.lang in ["en", "tr"] else "en")
	var re := _pattern(lang)
	var tags := RegEx.new()
	tags.compile("\\[[^\\]]*\\]")
	var out := ""
	var at := 0
	var linked := false
	var colors: Array[String] = []
	for tag in tags.search_all(text):
		var part := text.substr(at, tag.get_start() - at)
		out += part if linked else _decorate(part, re, lang, colors.has(str(data.number_color).to_lower()))
		var raw: String = tag.get_string()
		if raw.begins_with("[url"):
			linked = true
		elif raw == "[/url]":
			linked = false
		if raw.begins_with("[color="):
			colors.append(raw.trim_prefix("[color=").trim_suffix("]").to_lower())
		elif raw == "[/color]" and not colors.is_empty():
			colors.pop_back()
		out += raw
		at = tag.get_end()
	var rest := text.substr(at)
	return out + (rest if linked else _decorate(rest, re, lang, colors.has(str(data.number_color).to_lower())))

static func _decorate(text: String, re: RegEx, lang: String, numbers_colored := false) -> String:
	var out := ""
	var at := 0
	for m in re.search_all(_fold(text, lang)):
		out += text.substr(at, m.get_start() - at)
		var word: String = text.substr(m.get_start(), m.get_end() - m.get_start())
		var id: String = str(_aliases[lang].get(_fold(word, lang), ""))
		if id != "":
			var title: String = str(glossary()[id][lang].name)
			var meta: String = id if _fold(word, lang) == _fold(title, lang) else "%s|%s" % [id, word.uri_encode()]
			out += "[url=kw:%s][color=#%s]%s[/color][/url]" % [meta, color(id), word]
		elif numbers_colored:
			out += word
		else:
			out += "[color=%s]%s[/color]" % [data.number_color, word]
		at = m.get_end()
	return out + text.substr(at)

static func definition(id: String) -> String:
	if id.is_empty():
		return ""
	var lang := T.lang if T.lang in ["en", "tr"] else "en"
	var parts := id.split("|", false, 1)
	var keyword_id: String = parts[0]
	if not glossary().has(keyword_id):
		return ""
	var entry: Dictionary = glossary()[keyword_id][lang]
	var title: String = parts[1].uri_decode() if parts.size() > 1 else str(entry.name)
	return format("[b]%s[/b]\n%s" % [title, entry.definition], lang)
