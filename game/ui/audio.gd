extends Node
## Music and sound effects, all synthesized at start-up (no audio files needed).
## Two buses: Music and Effects, whose volumes come from the settings screen.

const RATE := 22050

var music: AudioStreamPlayer
var sfx := {}                # name -> AudioStreamWAV
var players: Array = []
var _thread: Thread


func _ready() -> void:
	for b in ["Music", "Effects"]:
		if AudioServer.get_bus_index(b) < 0:
			AudioServer.add_bus()
			var i := AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, b)
			AudioServer.set_bus_send(i, "Master")
	for k in 4:
		var p := AudioStreamPlayer.new()
		p.bus = "Effects"
		add_child(p)
		players.append(p)
	music = AudioStreamPlayer.new()
	music.bus = "Music"
	music.volume_db = -6
	add_child(music)
	sfx.click = _tone([[880, 0, .05]], .06, .25)
	sfx.tick = _tone([[660, 0, .08], [990, .0, .08]], .1, .18)
	sfx.chime = _tone([[784, 0, .5], [1175, .09, .6], [1568, .18, .7]], .9, .3)
	sfx.bell = _tone([[392, 0, 1.2], [587, 0, 1.0], [784, .02, .8]], 1.3, .35)
	sfx.fanfare = _tone([[523, 0, .35], [659, .12, .35], [784, .24, .45], [1047, .36, .9]], 1.3, .32)
	sfx.paper = _noise(.35, .25)
	_thread = Thread.new()
	_thread.start(_make_music)


func _exit_tree() -> void:
	if _thread and _thread.is_started():
		_thread.wait_to_finish()


func play(name: String) -> void:
	if not sfx.has(name):
		return
	for p in players:
		if not p.playing:
			p.stream = sfx[name]
			p.play()
			return
	players[0].stream = sfx[name]
	players[0].play()


static func set_volume(bus: String, v: float) -> void:
	var i := AudioServer.get_bus_index(bus)
	if i < 0:
		return
	AudioServer.set_bus_mute(i, v <= 0.001)
	AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v, 0.001)))


static func _wav(data: PackedByteArray, loop_end := 0) -> AudioStreamWAV:
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = data
	if loop_end > 0:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = loop_end
	return w


## Bell-like notes: each [freq, start s, decay s].
static func _tone(notes: Array, length: float, gain: float) -> AudioStreamWAV:
	var n := int(length * RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for note in notes:
		var f: float = note[0]
		var s0 := int(note[1] * RATE)
		var dec: float = note[2]
		for i in range(s0, n):
			var t := float(i - s0) / RATE
			var env := minf(1, t * 200) * exp(-t * 4.0 / dec)
			buf[i] += (sin(TAU * f * t) + .3 * sin(TAU * f * 2.01 * t) * exp(-t * 6)) * env
	return _wav(_pack(buf, gain))


static func _noise(length: float, gain: float) -> AudioStreamWAV:
	var n := int(length * RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var r := RandomNumberGenerator.new()
	r.seed = 7
	var lp := 0.0
	for i in n:
		var t := float(i) / RATE
		lp += (r.randf_range(-1, 1) - lp) * .35
		buf[i] = lp * sin(PI * t / length) * (0.6 + .4 * sin(t * 90))
	return _wav(_pack(buf, gain))


static func _pack(buf: PackedFloat32Array, gain: float) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(buf.size() * 2)
	for i in buf.size():
		out.encode_s16(i * 2, int(clampf(buf[i] * gain, -1, 1) * 32000))
	return out


## A calm 32-second loop: warm pad chords with a slow arpeggio on top.
func _make_music() -> void:
	var bars := [[48, 55, 64, 67], [45, 52, 60, 64], [41, 48, 57, 60], [43, 50, 59, 62]]   # C, Am, F, G (MIDI)
	var bar_len := 8.0
	var n := int(bar_len * bars.size() * RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for b in bars.size():
		var s0 := int(b * bar_len * RATE)
		var len_s := int((bar_len + 1.5) * RATE)
		for midi in bars[b]:
			var f := 440.0 * pow(2.0, (midi - 69) / 12.0)
			for i in len_s:
				var idx := (s0 + i) % n
				var t := float(i) / RATE
				var env := minf(1, t / 1.8) * clampf((bar_len + 1.5 - t) / 1.8, 0, 1)
				buf[idx] += (sin(TAU * f * t) + .5 * sin(TAU * f * 1.003 * t) + .18 * sin(TAU * f * 2 * t)) * env * .09
		# arpeggio: eight soft plucks per bar
		var top: Array = bars[b]
		for k in 8:
			var midi2: int = top[[1, 2, 3, 2, 1, 2, 3, 2][k]] + 12
			var f2 := 440.0 * pow(2.0, (midi2 - 69) / 12.0)
			var a0 := s0 + int(k * bar_len / 8.0 * RATE)
			for i in int(1.6 * RATE):
				var t := float(i) / RATE
				var idx := (a0 + i) % n
				buf[idx] += sin(TAU * f2 * t) * exp(-t * 2.6) * minf(1, t * 300) * .07
	var data := _pack(buf, 1.0)
	call_deferred("_music_ready", data, n)


func _music_ready(data: PackedByteArray, n: int) -> void:
	music.stream = _wav(data, n)
	music.play()
