extends RefCounted

const VOLUME := {"vol_master": ["Master volume", "Ana ses"], "vol_music": ["Music volume", "Müzik sesi"],
	"vol_sfx": ["Sound effects", "Ses efektleri"], "vol_ui": ["Interface volume", "Arayüz sesi"],
	"vol_ambience": ["Ambience volume", "Ortam sesi"]}
const TOGGLES := {"mute": ["Mute", "Sesi kapat"], "audio_candidates": ["Test sounds", "Test sesleri"]}

static func text(key: String, tr: bool) -> String:
	var locale := preload("res://ui/i18n.gd")
	var id := "set_" + key
	return locale.t(id) if locale.has(id) else VOLUME.get(key, TOGGLES.get(key))[int(tr)]
