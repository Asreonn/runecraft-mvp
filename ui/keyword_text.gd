extends RefCounted
## Single BBCode decorator for every tooltip/caption. Longest aliases win, whole Unicode words only;
## existing BBCode tags and links are preserved so callers may safely decorate twice.
const S := preload("res://ui/style.gd")
const T := preload("res://ui/i18n.gd")
static var data: Dictionary = {}
static var _patterns: Dictionary = {}
static var _aliases: Dictionary = {}

const EXTRA_KEYWORDS := {
	"control_resist": {
		"en": {
			"name": "Control resistance",
			"definition": "Freezing, stunning or holding the same enemy again and again builds control resistance (+25% per second of control, up to 75%). It shortens the duration of control effects on that enemy and fades after 4 s without control. Bosses also have their own.",
			"aliases": ["Control resistance", "control resistance"]
		},
		"tr": {
			"name": "Kontrol direnci",
			"definition": "Aynı düşmanı tekrar tekrar dondurmak, sersemletmek veya tutmak kontrol direnci biriktirir (kontrol altındaki her saniye +%25, en çok %75). Direnç, o düşmana uygulanan kontrol etkilerinin süresini kısaltır; 4 sn kontrolsüz kalınca söner. Bossların kendi direnci de vardır.",
			"aliases": ["Kontrol direnci", "kontrol direnci", "kontrol direncini", "kontrol direncinden"]
		},
		"color": "#9FD0FF",
		"family": null
	},
	"tick": {
		"en": {
			"name": "Tick",
			"definition": "One pulse of a lasting effect (Burn, Poison, Bleed, a field). A tick comes once per second at first; more stacks and some artifacts make ticks come faster.",
			"aliases": ["Tick", "Ticks", "tick", "ticks", "per tick"]
		},
		"tr": {
			"name": "Tik",
			"definition": "Süren bir etkinin (Yanma, Zehir, Kanama, alan) her vuruşu. Temelde saniyede bir tik gelir; yığınlar ve bazı eserler tikleri sıklaştırır.",
			"aliases": ["Tik", "Tikler", "tik", "tikte", "tikinde", "tikler", "tikleri", "tiklerinde"]
		},
		"color": "#C9B8FF",
		"family": null
	},
	"pressure": {
		"en": {
			"name": "Water Pressure",
			"definition": "A Wet enemy builds pressure: 1 at first, +1 every half second while it stays Wet, up to the cap. Water's direct hits deal more damage per point of pressure; at full pressure Decompression bursts.",
			"aliases": ["Water Pressure", "pressure", "full pressure"]
		},
		"tr": {
			"name": "Su Basıncı",
			"definition": "Islak düşmanda basınç birikir: önce 1, ıslak kaldıkça her yarım saniyede +1, sınıra kadar. Su’nun doğrudan isabetleri basınç puanı başına fazla hasar verir; basınç dolunca Basınç Boşalması patlar.",
			"aliases": ["Su Basıncı", "basınç", "basıncı", "basınç puanı", "Basınç doluyken", "basınç dolu"]
		},
		"color": "#6FB8FF",
		"family": null
	},
	"tier": {
		"en": {
			"name": "Tier",
			"definition": "Each Tier multiplies enemy HP by ×{hp} and enemy count by ×{count}. Mana and Faith rewards also grow.",
			"aliases": ["Tier", "Tiers", "T1", "T2", "T3", "T4", "T5"]
		},
		"tr": {
			"name": "Kademe",
			"definition": "Her Kademe düşman canını ×{hp}, sayısını ×{count} yapar. Mana ve İnanç ödülleri de artar.",
			"aliases": ["Kademe", "Kademesi", "T1", "T2", "T3", "T4", "T5"]
		},
		"color": "#F2C14E",
		"family": null
	},
	"seal_fast_swarm": {
		"en": {
			"name": "Fast Swarm",
			"definition": "Fast Swarm doubles runner weight during the opening waves of this map.",
			"aliases": ["Fast Swarm", "Fast Swarms"]
		},
		"tr": {
			"name": "Hızlı Sürü",
			"definition": "Hızlı Sürü, bu haritanın açılış dalgalarında koşucu ağırlığını 2 katına çıkarır.",
			"aliases": ["Hızlı Sürü", "Hızlı Sürüler"]
		},
		"color": "#F0A040",
		"family": null
	},
	"seal_shield_escort": {
		"en": {
			"name": "Shielded Escort",
			"definition": "Shielded Escort spawns 2 shielded soldiers beside every camp champion.",
			"aliases": ["Shielded Escort"]
		},
		"tr": {
			"name": "Kalkanlı Muhafız",
			"definition": "Kalkanlı Muhafız, her kamp şampiyonunun yanında 2 kalkanlı asker çıkarır.",
			"aliases": ["Kalkanlı Muhafız", "Kalkanlı eskort"]
		},
		"color": "#9FD6FF",
		"family": null
	},
	"seal_double_champion": {
		"en": {
			"name": "Double Champion",
			"definition": "Double Champion sends 2 champions from every camp on this map.",
			"aliases": ["Double Champion"]
		},
		"tr": {
			"name": "Çifte Şampiyon",
			"definition": "Çifte Şampiyon, bu haritada her kamptan 2 şampiyon birden yürütür.",
			"aliases": ["Çifte Şampiyon"]
		},
		"color": "#FF9EA8",
		"family": null
	},
	"seal_two_entries": {
		"en": {
			"name": "Two Entries",
			"definition": "Two Entries sends enemies toward the castle along two separate roads.",
			"aliases": ["Two Entries"]
		},
		"tr": {
			"name": "İki Giriş",
			"definition": "İki Giriş, düşmanların kaleye iki ayrı yoldan saldırmasına yol açar.",
			"aliases": ["İki Giriş"]
		},
		"color": "#F0A040",
		"family": null
	},
	"seal_no_terrain": {
		"en": {
			"name": "Barren Ground",
			"definition": "Barren Ground removes high ground and water tiles from this map.",
			"aliases": ["Barren Ground", "No terrain"]
		},
		"tr": {
			"name": "Arazisiz",
			"definition": "Arazisiz, haritadan yükselti ve su karolarını kaldırır.",
			"aliases": ["Arazisiz", "Arazisiz harita"]
		},
		"color": "#C9B796",
		"family": null
	},
	"seal_night": {
		"en": {
			"name": "Night",
			"definition": "Night reduces every tower's range by 0.5 tiles on this map.",
			"aliases": ["Night"]
		},
		"tr": {
			"name": "Gece",
			"definition": "Gece, bu haritada bütün kulelerin menzilini 0,5 karo kısaltır.",
			"aliases": ["Gece"]
		},
		"color": "#B79BFF",
		"family": null
	},
	"seal_bazaar_closed": {
		"en": {
			"name": "Closed Bazaar",
			"definition": "Closed Bazaar shuts down the castle stall and travelling merchants on this map.",
			"aliases": ["Closed Bazaar"]
		},
		"tr": {
			"name": "Kapalı Çarşı",
			"definition": "Kapalı Çarşı, bu haritada kale tezgâhını ve gezgin tüccarı kapatır.",
			"aliases": ["Kapalı Çarşı", "Çarşı kapalı"]
		},
		"color": "#FF9EA8",
		"family": null
	},
	"seal_castle15": {
		"en": {
			"name": "Fragile Castle",
			"definition": "Fragile Castle starts the castle with 15 max HP on this map.",
			"aliases": ["Fragile Castle"]
		},
		"tr": {
			"name": "Kırılgan Kale",
			"definition": "Kırılgan Kale, bu haritada kaleyi 15 azami canla başlatır.",
			"aliases": ["Kırılgan Kale"]
		},
		"color": "#FF9EA8",
		"family": null
	},
	"faith": {
		"en": {
			"name": "Faith",
			"definition": "Faith is persistent currency earned during runs and spent in the Faith Tree.",
			"aliases": ["Faith"]
		},
		"tr": {
			"name": "İnanç",
			"definition": "İnanç, koşularda kazanılıp kalıcı İnanç Ağacı’nda harcanan ödüldür.",
			"aliases": ["İnanç"]
		},
		"color": "#F2C14E",
		"family": null
	}
}


static func glossary() -> Dictionary:
	if data.is_empty():
		data = JSON.parse_string(FileAccess.get_file_as_string("res://data/keywords_v1.json"))
		if data.get("keywords") is Dictionary:
			for k in EXTRA_KEYWORDS:
				if k == "tier" or not data.keywords.has(k):
					data.keywords[k] = EXTRA_KEYWORDS[k]
			var tier: Dictionary = data.keywords.tier.duplicate(true)
			var cfg: Dictionary = preload("res://scripts/run_v3.gd").cfg().tier
			for lang in ["en", "tr"]:
				var hp := str(float(cfg.hp_growth))
				var count := str(float(cfg.count_growth))
				if lang == "tr":
					hp = hp.replace(".", ",")
					count = count.replace(".", ",")
				tier[lang].definition = str(tier[lang].definition).format({"hp": hp, "count": count})
			data.keywords.tier = tier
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
