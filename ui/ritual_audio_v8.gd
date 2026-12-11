extends RefCounted
## Small bounded PCM cues for v8 reveals; no imported audio or continuously playing sound.
const RATE := 22050
static var _streams: Dictionary = {}

static func cue(quality: String) -> AudioStreamWAV:
	if _streams.has(quality):
		return _streams[quality]
	var duration: float = {"common": 0.09, "uncommon": 0.12, "rare": 0.32, "epic": 0.45, "legendary": 0.85}.get(quality, 0.09)
	var tones: Array = {"common": [240.0, 960.0], "uncommon": [320.0, 1280.0], "rare": [880.0, 1320.0, 1760.0], "epic": [220.0, 277.18, 329.63], "legendary": [440.0, 880.0, 1320.0, 1760.0]}.get(quality, [240.0])
	var samples: int = ceili(duration * RATE)
	var bytes := PackedByteArray()
	bytes.resize(samples * 2)
	for i: int in samples:
		var time: float = float(i) / RATE
		var progress: float = float(i) / float(samples - 1)
		var attack: float = minf(1.0, time / (0.04 if quality == "epic" else 0.005))
		var envelope: float = attack * pow(1.0 - progress, 2.0) * exp(-3.0 * progress)
		var signal_value := 0.0
		for j: int in tones.size():
			signal_value += sin(TAU * float(tones[j]) * time) / float(j + 1)
		bytes.encode_s16(i * 2, roundi(signal_value * envelope * 6000.0 / float(tones.size())))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.stereo = false
	stream.loop_mode = AudioStreamWAV.LOOP_DISABLED
	stream.data = bytes
	_streams[quality] = stream
	return stream

static func play(parent: Node, quality: String) -> AudioStreamPlayer:
	if AudioServer.get_bus_index("UI") < 0:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, "UI")
	var player := AudioStreamPlayer.new()
	player.name = "RitualCue_" + quality
	player.stream = cue(quality)
	player.bus = "UI"
	player.volume_db = -12.0
	parent.add_child(player)
	player.finished.connect(player.queue_free)
	# Dummy/muted audio backends may not report finished; bound lifetime independently.
	var reference: WeakRef = weakref(player)
	parent.get_tree().create_timer(player.stream.get_length() + 0.2, true, false, true).timeout.connect(func() -> void:
		var remaining: Node = reference.get_ref()
		if remaining != null:
			remaining.queue_free())
	player.play()
	return player
