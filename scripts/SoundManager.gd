extends Node

# Pre-generated sound streams
var sfx_correct: AudioStreamWAV
var sfx_wrong: AudioStreamWAV
var sfx_jump: AudioStreamWAV
var sfx_game_over: AudioStreamWAV
var sfx_click: AudioStreamWAV

func _ready() -> void:
	# Generate sound effects on startup
	sfx_correct = generate_correct_sfx()
	sfx_wrong = generate_beep(110.0, 0.4, "square", 6.0)
	sfx_jump = generate_sweep(180.0, 450.0, 0.15, "sine")
	sfx_game_over = generate_game_over_sfx()
	sfx_click = generate_beep(600.0, 0.08, "sine", 10.0)

func play_sfx(stream: AudioStreamWAV) -> void:
	if stream == null:
		return
	var player = AudioStreamPlayer.new()
	add_child(player)
	player.stream = stream
	player.play()
	player.finished.connect(func():
		player.queue_free()
	)

func play_correct() -> void:
	play_sfx(sfx_correct)

func play_wrong() -> void:
	play_sfx(sfx_wrong)

func play_jump() -> void:
	play_sfx(sfx_jump)

func play_game_over() -> void:
	play_sfx(sfx_game_over)

func play_click() -> void:
	play_sfx(sfx_click)

# Base generator for single frequency beep
func generate_beep(frequency: float, duration: float, type: String = "sine", decay: float = 3.0) -> AudioStreamWAV:
	var sound = AudioStreamWAV.new()
	sound.format = AudioStreamWAV.FORMAT_16_BITS
	sound.mix_rate = 22050
	sound.stereo = false
	
	var num_samples = int(duration * sound.mix_rate)
	var data = PackedByteArray()
	data.resize(num_samples * 2)
	
	for i in range(num_samples):
		var t = float(i) / sound.mix_rate
		var val = 0.0
		if type == "sine":
			val = sin(2.0 * PI * frequency * t)
		elif type == "square":
			val = 1.0 if sin(2.0 * PI * frequency * t) >= 0.0 else -1.0
			
		# Apply decay envelope
		var envelope = exp(-decay * t / duration)
		val *= envelope
		
		var int_val = int(val * 14000.0) # Moderate volume
		int_val = clampi(int_val, -32768, 32767)
		data.encode_s16(i * 2, int_val)
		
	sound.data = data
	return sound

# Generator for frequency sweeps (like jump)
func generate_sweep(freq_start: float, freq_end: float, duration: float, type: String = "sine") -> AudioStreamWAV:
	var sound = AudioStreamWAV.new()
	sound.format = AudioStreamWAV.FORMAT_16_BITS
	sound.mix_rate = 22050
	sound.stereo = false
	
	var num_samples = int(duration * sound.mix_rate)
	var data = PackedByteArray()
	data.resize(num_samples * 2)
	
	var phase = 0.0
	for i in range(num_samples):
		var t = float(i) / sound.mix_rate
		var current_freq = lerp(freq_start, freq_end, t / duration)
		phase += 2.0 * PI * current_freq / sound.mix_rate
		
		var val = 0.0
		if type == "sine":
			val = sin(phase)
		elif type == "square":
			val = 1.0 if sin(phase) >= 0.0 else -1.0
			
		var envelope = exp(-2.0 * t / duration)
		val *= envelope
		
		var int_val = int(val * 14000.0)
		int_val = clampi(int_val, -32768, 32767)
		data.encode_s16(i * 2, int_val)
		
	sound.data = data
	return sound

# Compound SFX: Correct (Double high-pitched ding)
func generate_correct_sfx() -> AudioStreamWAV:
	var sound = AudioStreamWAV.new()
	sound.format = AudioStreamWAV.FORMAT_16_BITS
	sound.mix_rate = 22050
	sound.stereo = false
	
	var duration1 = 0.08
	var duration2 = 0.18
	var total_dur = duration1 + duration2
	var num_samples = int(total_dur * sound.mix_rate)
	var data = PackedByteArray()
	data.resize(num_samples * 2)
	
	var split_sample = int(duration1 * sound.mix_rate)
	
	for i in range(num_samples):
		var val = 0.0
		if i < split_sample:
			var t = float(i) / sound.mix_rate
			val = sin(2.0 * PI * 659.25 * t) # E5
			val *= exp(-3.0 * t / duration1)
		else:
			var t = float(i - split_sample) / sound.mix_rate
			val = sin(2.0 * PI * 880.00 * t) # A5
			val *= exp(-2.0 * t / duration2)
			
		var int_val = int(val * 14000.0)
		int_val = clampi(int_val, -32768, 32767)
		data.encode_s16(i * 2, int_val)
		
	sound.data = data
	return sound

# Compound SFX: Game Over (Sad descending tune)
func generate_game_over_sfx() -> AudioStreamWAV:
	var sound = AudioStreamWAV.new()
	sound.format = AudioStreamWAV.FORMAT_16_BITS
	sound.mix_rate = 22050
	sound.stereo = false
	
	# Play 4 notes: C4 (261.63), G3 (196.00), E3 (164.81), C3 (130.81)
	var note_dur = 0.15
	var total_dur = note_dur * 4
	var num_samples = int(total_dur * sound.mix_rate)
	var data = PackedByteArray()
	data.resize(num_samples * 2)
	
	var note_freqs = [261.63, 196.00, 164.81, 130.81]
	var samples_per_note = int(note_dur * sound.mix_rate)
	
	for i in range(num_samples):
		var note_idx = clampi(i / samples_per_note, 0, 3)
		var sample_in_note = i % samples_per_note
		var t = float(sample_in_note) / sound.mix_rate
		
		var val = 0.0
		# Square wave for a retro feel
		val = 1.0 if sin(2.0 * PI * note_freqs[note_idx] * t) >= 0.0 else -1.0
		# Fade out each note slightly, and fade the last note even more
		var decay_speed = 3.0 if note_idx < 3 else 1.5
		val *= exp(-decay_speed * t / note_dur)
		
		var int_val = int(val * 10000.0)
		int_val = clampi(int_val, -32768, 32767)
		data.encode_s16(i * 2, int_val)
		
	sound.data = data
	return sound
