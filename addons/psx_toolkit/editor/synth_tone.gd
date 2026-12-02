@tool
extends RefCounted

static func create(start_hz: float, end_hz: float, seconds: float, grit: float) -> AudioStreamWAV:
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = 12000
	var frames := roundi(seconds * stream.mix_rate)
	var samples := PackedByteArray()
	samples.resize(frames * 2)
	var phase := 0.0
	var noise := RandomNumberGenerator.new()
	noise.seed = 17
	for i in frames:
		var t := float(i) / frames
		phase += TAU * lerpf(start_hz, end_hz, t) / stream.mix_rate
		var envelope := minf(1, i / 36.0) * pow(1 - t, 1.6)
		var sample := lerpf(sin(phase) + 0.18 * sin(phase * 2), noise.randf_range(-1, 1), grit)
		samples.encode_s16(i * 2, roundi(sample * envelope * 16000))
	stream.data = samples
	return stream
