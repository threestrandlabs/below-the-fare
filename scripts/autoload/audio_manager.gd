extends Node
## Procedural audio manager using AudioStreamGenerator, safe in headless and web builds.

const MIX_RATE := 22050.0

var muted: bool = false
var _sfx_player: AudioStreamPlayer = null
var _sfx_gen: AudioStreamGenerator = null
var _phase: float = 0.0


func _ready() -> void:
	if _is_audio_unavailable():
		return
	_sfx_gen = AudioStreamGenerator.new()
	_sfx_gen.mix_rate = MIX_RATE
	_sfx_gen.buffer_length = 0.25
	_sfx_player = AudioStreamPlayer.new()
	_sfx_player.stream = _sfx_gen
	_sfx_player.volume_db = -14.0
	add_child(_sfx_player)


func play_step() -> void:
	_play_blip(165.0, 0.045, 0.22)


func play_ui_click() -> void:
	_play_blip(420.0, 0.035, 0.25)


func play_payout() -> void:
	_play_blip(580.0, 0.09, 0.3)


func play_alert() -> void:
	_play_blip(210.0, 0.11, 0.3)


func _is_audio_unavailable() -> bool:
	return (
		muted
		or DisplayServer.get_name() == "headless"
		or AudioServer.get_driver_name() == "Dummy"
	)


func _play_blip(freq: float, duration: float, amp: float) -> void:
	if _is_audio_unavailable() or _sfx_player == null:
		return
	if not _sfx_player.playing:
		_sfx_player.play()
	var playback: AudioStreamPlayback = _sfx_player.get_stream_playback()
	if not (playback is AudioStreamGeneratorPlayback):
		return
	var gen_pb := playback as AudioStreamGeneratorPlayback
	var available := gen_pb.get_frames_available()
	var count := mini(available, int(MIX_RATE * duration))
	if count <= 0:
		return
	var inc := freq / MIX_RATE
	for i in range(count):
		var env := 1.0 - float(i) / float(count)
		var sample := sin(_phase * TAU) * amp * env
		gen_pb.push_frame(Vector2(sample, sample))
		_phase = fmod(_phase + inc, 1.0)
