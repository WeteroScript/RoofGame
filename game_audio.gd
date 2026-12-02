extends RefCounted
## Small shared PCM sound bank. Generated locally; no external assets or downloads.
const RATE := 22050
static var _cache: Dictionary = {}

static func stream(kind: String) -> AudioStreamWAV:
	if _cache.has(kind):
		return _cache[kind]
	var duration := 0.18
	match kind:
		"walk": duration = 0.22
		"run": duration = 0.25
		"jump": duration = 0.18
		"land": duration = 0.32
		"door_open", "door_close": duration = 0.70
		"lift_slide": duration = 1.05
		"lift_motor", "wind_loop": duration = 1.0
		"arrival": duration = 0.65
		"break": duration = 0.48
		"metal_drop": duration = 0.38
		"equip": duration = 0.24
		"success", "error": duration = 0.30
		"click": duration = 0.09
	var count := int(duration * RATE)
	var pcm := PackedByteArray()
	pcm.resize(count * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 9231 + kind.hash()
	var filtered := 0.0
	for i in count:
		var t := float(i) / RATE
		var noise := rng.randf_range(-1.0,1.0)
		filtered = lerpf(filtered,noise,0.18)
		var sample := 0.0
		match kind:
			"walk", "run", "jump", "land":
				var weight := 1.0 if kind == "walk" else 1.35
				var impact := exp(-t*24.0)
				var scuff := exp(-absf(t-0.09)*29.0)
				sample = weight*(0.34*sin(TAU*84.0*t)*impact+0.65*filtered*impact+0.20*noise*scuff)
			"door_open", "door_close":
				var motion := sin(PI*t/duration)
				var squeak := sin(TAU*(165.0*t+35.0*t*t)) * 0.13
				var hit_time := 0.06 if kind == "door_open" else 0.54
				var hit := exp(-maxf(0.0,t-hit_time)*33.0) if t>=hit_time else 0.0
				sample = motion*(filtered*0.48+squeak)+hit*(0.46*noise+0.30*sin(TAU*115.0*t))
			"lift_slide":
				var env := sin(PI*t/duration)
				sample = env*(0.30*filtered+0.10*sin(TAU*92.0*t)+0.05*sin(TAU*187.0*t))
			"wind_loop":
				sample = filtered*0.55+noise*0.08
			"lift_motor":
				sample = 0.16*sin(TAU*48.0*t)+0.08*sin(TAU*96.0*t)+0.05*sin(TAU*144.0*t)
			"break", "metal_drop":
				var hit := exp(-t*21.0)
				var ring := exp(-t*9.0)
				sample = noise*hit*0.58+ring*(0.23*sin(TAU*720.0*t)+0.16*sin(TAU*1180.0*t)+0.10*sin(TAU*1740.0*t))
				if kind == "break" and t>0.10:
					sample += 0.27*noise*exp(-(t-0.10)*30.0)
			"equip":
				sample = 0.38*noise*exp(-t*24.0)+0.12*sin(TAU*410.0*t)*exp(-t*15.0)
			"arrival", "success":
				var frequency := 660.0 if t<duration*0.44 else 880.0
				var local_t := t if t<duration*0.44 else t-duration*0.44
				sample = 0.33*sin(TAU*frequency*local_t)*exp(-local_t*9.0)*minf(1.0,local_t*160.0)
			"error":
				sample = 0.30*sin(TAU*180.0*t)*exp(-t*8.0)
			_:
				sample = (0.25*noise+0.25*sin(TAU*950.0*t))*exp(-t*52.0)
		if kind not in ["lift_motor","wind_loop"]:
			sample *= minf(1.0,t*500.0)*minf(1.0,(duration-t)*100.0)
		pcm.encode_s16(i*2,int(clampf(sample,-1.0,1.0)*28000.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.stereo = false
	wav.data = pcm
	if kind in ["lift_motor","wind_loop"]:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = count
	_cache[kind] = wav
	return wav


static func play_at(source: Node3D, kind: String, volume := -12.0, pitch := 1.0) -> void:
	var sound := AudioStreamPlayer3D.new()
	sound.stream = stream(kind)
	sound.volume_db = volume
	sound.pitch_scale = pitch
	sound.max_distance = 15.0
	sound.unit_size = 3.0
	source.add_child(sound)
	sound.finished.connect(sound.queue_free)
	sound.play()


static func play_ui(source: Node, kind: String, volume := -18.0, pitch := 1.0) -> void:
	var sound := AudioStreamPlayer.new()
	sound.stream = stream(kind)
	sound.volume_db = volume
	sound.pitch_scale = pitch
	# Keep short effects alive when a modal window closes.
	source.get_tree().current_scene.add_child(sound)
	sound.finished.connect(sound.queue_free)
	sound.play()
