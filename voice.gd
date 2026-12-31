extends Node3D

const SAMPLE_RATE: int = 48000
var current_sample_rate: int = SAMPLE_RATE
var voice_playback: AudioStreamGeneratorPlayback = null
var voice_stream_player: AudioStreamPlayer3D = null

var is_open_mic: bool = true



func _ready() -> void:
	if get_parent().name.is_valid_int():
		set_multiplayer_authority(get_parent().name.to_int())
	
	setup_stream()

func setup_stream() -> void:
	voice_stream_player = $VoicePlayer
	
	voice_stream_player.unit_size = 5.0
	voice_stream_player.max_distance = 30.0
	voice_stream_player.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	
	var generator := AudioStreamGenerator.new()
	generator.mix_rate = current_sample_rate
	voice_stream_player.stream = generator
	voice_stream_player.play()
	
	voice_playback = voice_stream_player.get_stream_playback()



func _input(event: InputEvent) -> void:
	if not is_multiplayer_authority(): return
		
	if event.is_action_pressed("voice_mute"):
		is_open_mic = not is_open_mic
		record_voice(is_open_mic)
		$"../UI/MicMuted".visible = !is_open_mic
	
	if $"../UI/MicMuted".visible == true: return
	if event.is_action_pressed("voice_talk"):
		record_voice(true)
		$"../UI/Mic".show()
	if event.is_action_released("voice_talk"):
		if not is_open_mic:
			record_voice(false)
			$"../UI/Mic".hide()



func record_voice(is_recording: bool) -> void:
	Steam.setInGameVoiceSpeaking(Steam.getSteamID(), is_recording)
	if is_recording:
		Steam.startVoiceRecording()
	else:
		Steam.stopVoiceRecording()

func _process(_delta: float) -> void:
	if is_multiplayer_authority():
		check_for_voice()

func check_for_voice() -> void:
	var voice_data: Dictionary = Steam.getVoice()
	var result: int = voice_data.get("result", -1)
	var bytes_written: int = voice_data.get("written", voice_data.get("size", 0))
	
	if result == Steam.VoiceResult.VOICE_RESULT_OK and bytes_written > 0:
		if voice_data.has("buffer") and voice_data["buffer"].size() > 0:
			process_voice_data.rpc(voice_data["buffer"])

@rpc("any_peer", "call_local", "unreliable")
func process_voice_data(voice_data: PackedByteArray) -> void:
	var decompressed: Dictionary = Steam.decompressVoice(voice_data, current_sample_rate)
	if decompressed.get("result") == Steam.VoiceResult.VOICE_RESULT_OK and decompressed.get("size", 0) > 0:
		var size: int = decompressed["size"]
		var uncompressed: PackedByteArray = decompressed["uncompressed"]
		var frames := PackedVector2Array()
		@warning_ignore("integer_division")
		frames.resize(size / 2)
		
		for i in range(0, size, 2):
			var sample_int: int = uncompressed.decode_s16(i)
			var amp: float = float(sample_int) / 32768.0
			frames[i / 2.0] = Vector2(amp, amp)
			
		if voice_playback and voice_playback.is_playing and !is_multiplayer_authority():
			var available: int = voice_playback.get_frames_available()
			if available >= frames.size():
				voice_playback.push_buffer(frames)
			elif available > 0:
				voice_playback.push_buffer(frames.slice(0, available))
