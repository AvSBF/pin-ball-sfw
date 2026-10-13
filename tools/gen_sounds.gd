extends SceneTree

const RATE := 44100
const OUT_DIR := "res://Audio"


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	print("button err=", _save("button", _button()))
	print("hover err=", _save("hover", _hover()))
	print("hit err=", _save("hit", _hit()))
	print("bumper err=", _save("bumper", _bumper()))
	print("coin err=", _save("coin", _coin()))
	print("win err=", _save("win", _win()))
	print("countdown err=", _save("countdown", _countdown()))
	print("heart_up err=", _save("heart_up", _heart_up()))
	print("heart_down err=", _save("heart_down", _heart_down()))
	print("challenge err=", _save("challenge", _challenge()))
	print("lose err=", _save("lose", _lose()))
	quit()


func _countdown() -> PackedFloat32Array:
	return _tone(660.0, 620.0, 0.12, 0.002, 1.8, 1)


func _heart_up() -> PackedFloat32Array:
	return _tone(660.0, 990.0, 0.14, 0.003, 1.6, 1)


func _heart_down() -> PackedFloat32Array:
	var down := _tone(440.0, 220.0, 0.28, 0.003, 1.5, 0)
	var thud := _tone(160.0, 110.0, 0.2, 0.002, 2.0, 0)
	return _mix(down, thud, 0.0, 0.8)


func _challenge() -> PackedFloat32Array:
	var hit := _noise(0.06, 0.001, 2.0, 0.4)
	var a := _tone(330.0, 330.0, 0.3, 0.003, 1.5, 1)
	var b := _tone(466.0, 466.0, 0.3, 0.003, 1.5, 1)
	var out := _mix(hit, a, 0.0, 0.7)
	return _mix(out, b, 0.0, 0.6)


func _lose() -> PackedFloat32Array:
	var notes := [523.25, 392.0, 329.63, 261.63]
	var out := PackedFloat32Array()
	var at := 0.0
	for freq in notes:
		var note := _tone(float(freq), float(freq), 0.25, 0.004, 1.5, 0)
		out = _mix(out, note, at, 0.9)
		at += 0.14
	return out


func _save(sound_name: String, samples: PackedFloat32Array) -> Error:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in samples.size():
		var value := int(clampf(samples[i], -1.0, 1.0) * 32767.0)
		bytes[i * 2] = value & 0xFF
		bytes[i * 2 + 1] = (value >> 8) & 0xFF
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.stereo = false
	stream.data = bytes
	return stream.save_to_wav("%s/%s.wav" % [OUT_DIR, sound_name])


func _envelope(t: float, length: float, attack: float, decay_power: float) -> float:
	if t < 0.0 or t > length:
		return 0.0
	if t < attack:
		return t / attack
	return pow(1.0 - (t - attack) / (length - attack), decay_power)


func _tone(freq_start: float, freq_end: float, length: float, attack: float,
		decay_power: float, wave := 0) -> PackedFloat32Array:
	var count := int(length * RATE)
	var samples := PackedFloat32Array()
	samples.resize(count)
	var phase := 0.0
	for i in count:
		var t := float(i) / RATE
		var freq := lerpf(freq_start, freq_end, t / length)
		phase += TAU * freq / RATE
		var value := sin(phase)
		if wave == 1:
			value = sin(phase) * 0.7 + sin(phase * 2.0) * 0.3
		elif wave == 2:
			value = 1.0 if sin(phase) >= 0.0 else -1.0
		samples[i] = value * _envelope(t, length, attack, decay_power)
	return samples


func _noise(length: float, attack: float, decay_power: float,
		lowpass := 0.0) -> PackedFloat32Array:
	var count := int(length * RATE)
	var samples := PackedFloat32Array()
	samples.resize(count)
	var prev := 0.0
	for i in count:
		var t := float(i) / RATE
		var value := randf_range(-1.0, 1.0)
		if lowpass > 0.0:
			value = lerpf(prev, value, lowpass)
			prev = value
		samples[i] = value * _envelope(t, length, attack, decay_power)
	return samples


func _mix(a: PackedFloat32Array, b: PackedFloat32Array, offset: float,
		gain := 1.0) -> PackedFloat32Array:
	var start := int(offset * RATE)
	var count := maxi(a.size(), start + b.size())
	var out := PackedFloat32Array()
	out.resize(count)
	for i in a.size():
		out[i] = a[i]
	for i in b.size():
		var j := start + i
		if j < count:
			out[j] += b[i] * gain
	return out


func _button() -> PackedFloat32Array:
	var a := _tone(880.0, 880.0, 0.05, 0.002, 1.6, 1)
	var b := _tone(1320.0, 1320.0, 0.07, 0.002, 1.8, 1)
	return _mix(a, b, 0.03, 0.8)


func _hover() -> PackedFloat32Array:
	return _tone(1700.0, 1500.0, 0.045, 0.003, 2.0, 0)


func _hit() -> PackedFloat32Array:
	var click := _noise(0.05, 0.001, 2.2, 0.55)
	var thump := _tone(220.0, 140.0, 0.06, 0.001, 2.0, 0)
	return _mix(click, thump, 0.0, 0.9)


func _bumper() -> PackedFloat32Array:
	var click := _noise(0.09, 0.001, 2.0, 0.45)
	var thump := _tone(320.0, 120.0, 0.11, 0.001, 1.8, 1)
	return _mix(click, thump, 0.0, 1.0)


func _coin() -> PackedFloat32Array:
	var a := _tone(1046.5, 1046.5, 0.09, 0.002, 1.8, 1)
	var b := _tone(1568.0, 1568.0, 0.16, 0.002, 2.2, 1)
	return _mix(a, b, 0.07, 0.9)


func _win() -> PackedFloat32Array:
	var notes := [523.25, 659.25, 783.99, 1046.5]
	var out := PackedFloat32Array()
	var at := 0.0
	for freq in notes:
		var note := _tone(float(freq), float(freq), 0.22, 0.004, 1.6, 1)
		out = _mix(out, note, at, 0.9)
		at += 0.11
	return out
