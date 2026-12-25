extends SceneTree

func _initialize(): call_deferred("run")

func run():
	var d = load("res://sound/director.gd").new()
	root.add_child(d)
	var cfg = load("res://core/preferences.gd").BASE.duplicate()
	d.setup(cfg)
	for key in ["k74", "kedr", "pm", "toz", "sokol", "step_metal", "step_grass", "step_water", "step_wood", "step_dirt", "step_hard", "hit_soft", "hit_stone", "hit_metal", "hit_dirt", "hit_wood", "brass", "gear", "splash", "bird"]:
		var count = 5 if key.begins_with("step_") else (4 if key == "bird" else 3)
		for i in count:
			assert(d.clip(key + str(i)).get_length() > 0.03)
		assert(d.sample(key) != d.sample(key))
	for key in "tap hover deny cash success defeat pulse drink equip med breath hurt dry radio door locked search zip magout magin safety shell bolt thunder down crack horn motor".split(" "):
		assert(d.clip(key).get_length() > 0.03)
	print("Loaded ",d.clips.size()," audio streams")
	var mic = AudioEffectCapture.new()
	mic.buffer_length = 20
	AudioServer.add_bus_effect(0, mic)
	d.focus(false)
	assert(AudioServer.is_bus_mute(0))
	d.focus(true)
	assert(not AudioServer.is_bus_mute(0))
	d.screen("game", true)
	d.ambience("clear")
	for i in 12: d.pulse(.05)
	d.play_local("step_grass", .71)
	await create_timer(.36).timeout
	d.play_local("step_dirt", .84)
	await create_timer(.48).timeout
	d.play_local("k74")
	await create_timer(.132).timeout
	d.play_local("k74")
	await create_timer(.102).timeout
	d.play_local("k74")
	await create_timer(.67).timeout
	d.play_local("magout")
	await create_timer(1.1).timeout
	d.play_local("magin")
	await create_timer(.34).timeout
	d.play_local("bolt")
	await create_timer(.56).timeout
	d.play_local("step_water")
	await create_timer(.46).timeout
	d.play_local("step_water")
	await create_timer(.46).timeout
	d.play_local("toz")
	await create_timer(1.34).timeout
	var frames = mic.get_frames_available()
	var data = mic.get_buffer(frames).to_byte_array()
	var peak = 0.0
	var rms = 0.0
	for v in data.to_float32_array():
		peak = maxf(peak, absf(v))
		rms += v * v
	rms = sqrt(rms / (frames * 2.0))
	print("Audio frames ", frames, " peak ", peak, " RMS ", rms)
	assert(peak > 0.15 and peak < 1.0 and rms > .008)
	if OS.get_environment("CAPTURE_AUDIO"):
		var wav = AudioStreamWAV.new()
		var pcm = PackedByteArray()
		pcm.resize(frames * 4)
		for i in frames * 2:
			pcm.encode_s16(2 * i, roundi(data.decode_float(4 * i) * 32767))
		wav.data = pcm
		wav.format = AudioStreamWAV.FORMAT_16_BITS
		wav.stereo = true
		wav.mix_rate = AudioServer.get_mix_rate()
		wav.save_to_wav(OS.get_environment("CAPTURE_AUDIO"))
	AudioServer.remove_bus_effect(0, AudioServer.get_bus_effect_count(0)-1)
	d.ambience("")
	d.queue_free()
	await create_timer(.5).timeout
	print("Audio OK")
	quit()
