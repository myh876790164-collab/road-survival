# 声音：全部用代码合成，不需要音频文件。开游戏时在后台算好（不卡画面），之后直接播放
# 用法：main.snd.play("boom", 位置)；位置离车越远越小声。引擎、雨、风、夜里的虫鸣是一直循环的，按情况自动调大小
extends Node

const RATE := 22050
# 网页版的提示音：[音高, 时长] 一个接一个
const NOTES := {
	"click": [[660, 0.05]],
	"build": [[392, 0.07], [523, 0.1]],
	"coin": [[880, 0.05], [1175, 0.09]],
	"bad": [[220, 0.1], [165, 0.16]],
	"night": [[220, 0.25], [165, 0.4]],
	"dawn": [[523, 0.12], [659, 0.12], [784, 0.25]],
	"over": [[330, 0.25], [262, 0.25], [196, 0.6]],
	"win": [[523, 0.1], [659, 0.1], [784, 0.1], [1047, 0.4]],
	"alarm": [[740, 0.16], [554, 0.16], [740, 0.16], [554, 0.22]],
}
const VOL := {"click": -12.0, "shot": -13.0, "laser": -15.0, "zap": -13.0, "shotgun": -9.0, "flame": -17.0, "hit": -10.0, "splat": -15.0, "coin": -9.0, "boom": -4.0, "thunder": -3.0}
const GAP := {"shot": 0.07, "laser": 0.08, "zap": 0.1, "flame": 0.22, "hit": 0.14, "splat": 0.08, "boom": 0.07, "thud": 0.1}

var main: Node
var streams := {}
var pool: Array = []
var last := {}
var loops := {}          # 名字 -> AudioStreamPlayer
var muted := false       # 测试截图时不出声
var task := -1
var ready_all := false
var gen_ms := 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for k in 20:
		var p := AudioStreamPlayer.new()
		add_child(p)
		pool.append(p)
	for k in ["engine", "emotor", "rain", "wind", "bugs", "fire"]:
		var p := AudioStreamPlayer.new()
		p.volume_db = -80.0
		add_child(p)
		loops[k] = p
	if not muted:
		task = WorkerThreadPool.add_task(_make_all)

func _exit_tree() -> void:
	if task != -1:
		WorkerThreadPool.wait_for_task_completion(task)
		task = -1

func play(n: String, pos = null, vol := 0.0) -> void:
	if muted or not ready_all or main.cfg.vol <= 0.0 or not streams.has(n):
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now - last.get(n, -9.0) < GAP.get(n, 0.05):
		return
	var db: float = VOL.get(n, -8.0) + vol + linear_to_db(main.cfg.vol)
	if pos != null and main.car:
		var d: float = (pos as Vector3).distance_to(main.car.global_position)
		if d > 70.0:
			return
		db -= d * 0.28
	last[n] = now
	for p in pool:
		if not p.playing:
			p.stream = streams[n]
			p.volume_db = db
			p.pitch_scale = randf_range(0.93, 1.07) if not NOTES.has(n) else 1.0
			p.play()
			return

# ---------------- 循环的声音 ----------------
func _loop(k: String, v: float, pitch := 1.0) -> void:   # v = 0~1 的音量
	var p: AudioStreamPlayer = loops[k]
	v *= main.cfg.amb
	var want := linear_to_db(v) if v > 0.001 else -80.0
	p.volume_db = want if want > p.volume_db + 30.0 else lerpf(p.volume_db, want, 0.08)
	p.pitch_scale = maxf(0.1, pitch)
	if v > 0.001 and not p.playing:
		p.stream = streams[k]
		p.volume_db = -50.0
		p.play()
	elif v <= 0.001 and p.playing and p.volume_db < -60.0:
		p.stop()

func _process(_dt: float) -> void:
	if muted or not ready_all:
		return
	if task != -1:
		WorkerThreadPool.wait_for_task_completion(task)
		task = -1
	if not main.started or main.over:
		for k in loops:
			_loop(k, 0.35 if k == "fire" and main.title_node != null and not main.started else 0.0)
		return
	var car: Node3D = main.car
	var quiet := 0.35 if get_tree().paused else 1.0
	var run: float = clampf(car.speed / 20.0, 0.0, 1.5)
	var on: bool = not car.broken and not get_tree().paused and (car.speed > 0.3 or (car.auto and not car.locked))
	var elec: bool = car.V.has("electric") or car.eng_electric > 0.0
	_loop("engine", (0.1 + run * 0.14) if on and not elec else 0.0, 0.75 + run * 0.95)
	_loop("emotor", (0.05 + run * 0.09) if on and elec else 0.0, 0.6 + run * 1.1)
	var w: Node3D = main.weather
	var a: float = w.amount if not main.dun.active else 0.0
	_loop("rain", 0.3 * a * quiet if w.kind == "rain" else 0.0)
	_loop("wind", (0.34 * a if w.kind in ["sand", "snow", "rad"] else 0.04 + run * 0.07) * quiet, 1.0 + run * 0.15)
	_loop("bugs", 0.05 * quiet if main.night > 0.75 and a < 0.2 and not main.dun.active else 0.0)
	_loop("fire", 0.0)

# ---------------- 合成 ----------------
func _wav(s: PackedFloat32Array, loop := false, gain := 0.9) -> AudioStreamWAV:
	var pk := 0.001
	for v in s:
		pk = maxf(pk, absf(v))
	var b := PackedByteArray()
	b.resize(s.size() * 2)
	var k := gain / pk * 32767.0
	for i in s.size():
		b.encode_s16(i * 2, int(s[i] * k))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = b
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_end = s.size()
	return w

func _make_all() -> void:
	var t0 := Time.get_ticks_msec()
	var out := {}
	for n in NOTES:
		out[n] = _wav(_notes(NOTES[n]), false, 0.55)
	# 枪声 / 爆炸类：噪声（越来越闷）+ 往下掉的低音
	out.shot = _wav(_bang(0.16, 0.55, 0.12, 190.0, 60.0, 0.5, 26.0))
	out.shotgun = _wav(_bang(0.32, 0.5, 0.07, 150.0, 45.0, 0.8, 13.0))
	out.cannon = _wav(_bang(0.6, 0.35, 0.03, 120.0, 34.0, 1.2, 7.0))
	out.boom = _wav(_bang(1.1, 0.3, 0.012, 95.0, 26.0, 1.3, 4.0))
	out.thunder = _wav(_bang(2.4, 0.22, 0.006, 60.0, 24.0, 0.5, 1.7, 0.6))
	out.crash = _wav(_crash())
	out.thud = _wav(_bang(0.22, 0.12, 0.04, 130.0, 48.0, 1.4, 16.0))
	out.hit = _wav(_bang(0.14, 0.2, 0.06, 210.0, 90.0, 1.0, 24.0))
	out.splat = _wav(_bang(0.2, 0.3, 0.02, 320.0, 70.0, 0.4, 18.0, 0.35))
	out.rocket = _wav(_whoosh(0.55, 0.05, 0.3))
	out.flame = _wav(_whoosh(0.4, 0.12, 0.06))
	out.door = _wav(_bang(0.18, 0.1, 0.05, 170.0, 80.0, 1.0, 20.0))
	# 激光、电弧、引力、传送：滑音
	out.laser = _wav(_sweep(0.16, 1700.0, 320.0, 0.25, 12.0))
	out.rail = _wav(_sweep(0.4, 2400.0, 90.0, 0.5, 7.0))
	out.zap = _wav(_zap())
	out.grav = _wav(_sweep(0.8, 60.0, 340.0, 0.1, 2.0))
	out.warp = _wav(_sweep(1.4, 120.0, 1400.0, 0.15, 1.2))
	# 循环
	out.engine = _wav(_engine(), true, 0.8)
	out.emotor = _wav(_emotor(), true, 0.6)
	out.rain = _wav(_noise_loop(2.0, 0.55, 0.12, 0.0), true, 0.7)
	out.wind = _wav(_noise_loop(4.0, 0.035, 0.0, 0.6), true, 0.8)
	out.bugs = _wav(_bugs(), true, 0.5)
	out.fire = _wav(_fire_loop(), true, 0.7)
	streams = out
	gen_ms = Time.get_ticks_msec() - t0
	ready_all = true

func _buf(sec: float) -> PackedFloat32Array:
	var s := PackedFloat32Array()
	s.resize(int(sec * RATE))
	return s

func _notes(ns: Array) -> PackedFloat32Array:
	var tot := 0.12
	for n in ns:
		tot += n[1] * 0.9
	var s := _buf(tot)
	var t0 := 0.0
	for n in ns:
		var f: float = n[0]
		var len_s: float = n[1] + 0.1
		var st := int(t0 * RATE)
		for i in int(len_s * RATE):
			if st + i >= s.size():
				break
			var t := i / float(RATE)
			var ph := t * f
			var tri := absf(fmod(ph, 1.0) * 4.0 - 2.0) - 1.0
			s[st + i] += (tri * 0.7 + sin(ph * TAU * 2.0) * 0.2) * exp(-t * 4.0 / n[1]) * minf(1.0, t * 400.0)
		t0 += n[1] * 0.9
	return s

# lp0→lp1 = 噪声的低通从亮到闷；f0→f1 = 低音往下掉；low = 低音多大；dec = 衰减多快；rumble = 一阵阵的起伏
func _bang(sec: float, lp0: float, lp1: float, f0: float, f1: float, low: float, dec: float, rumble := 0.0) -> PackedFloat32Array:
	var s := _buf(sec)
	var y := 0.0
	var ph := 0.0
	var n := s.size()
	for i in n:
		var k := i / float(n)
		var t := i / float(RATE)
		y += (randf_range(-1, 1) - y) * lerpf(lp0, lp1, sqrt(k))
		ph += lerpf(f0, f1, sqrt(k)) / RATE
		var e := exp(-t * dec) * (1.0 - k) * minf(1.0, t * 900.0)
		if rumble > 0.0:
			e *= 1.0 - rumble * (0.5 + 0.5 * sin(t * 23.0 + sin(t * 7.0) * 3.0))
		s[i] = (y * 1.4 + sin(ph * TAU) * low) * e
	return s

func _crash() -> PackedFloat32Array:
	var s := _bang(0.7, 0.6, 0.05, 140.0, 40.0, 0.8, 7.0)
	for j in 7:   # 金属叮当
		var st := int(randf() * 0.3 * RATE)
		var f := randf_range(700, 2600)
		for i in int(0.22 * RATE):
			if st + i < s.size():
				var t := i / float(RATE)
				s[st + i] += sin(t * f * TAU) * exp(-t * 24.0) * 0.22
	return s

func _whoosh(sec: float, lp: float, peak: float) -> PackedFloat32Array:
	var s := _buf(sec)
	var y := 0.0
	var n := s.size()
	for i in n:
		var k := i / float(n)
		var e := minf(1.0, k / peak) * pow(1.0 - k, 1.5)
		y += (randf_range(-1, 1) - y) * (lp + e * 0.22)
		s[i] = y * e
	return s

func _sweep(sec: float, f0: float, f1: float, noise: float, dec: float) -> PackedFloat32Array:
	var s := _buf(sec)
	var ph := 0.0
	var n := s.size()
	for i in n:
		var k := i / float(n)
		ph += f0 * pow(f1 / f0, k) / RATE
		var t := i / float(RATE)
		s[i] = (sin(ph * TAU) + sin(ph * TAU * 2.01) * 0.35 + randf_range(-1, 1) * noise) * exp(-t * dec) * minf(1.0, t * 300.0) * minf(1.0, (1.0 - k) * 8.0)
	return s

func _zap() -> PackedFloat32Array:
	var s := _buf(0.26)
	var f := 900.0
	var ph := 0.0
	for i in s.size():
		if i % 90 == 0:
			f = randf_range(300, 2600)
		ph += f / RATE
		var t := i / float(RATE)
		s[i] = (signf(sin(ph * TAU)) * 0.5 + randf_range(-1, 1) * 0.5) * exp(-t * 13.0)
	return s

# 引擎：一秒 = 整数个周期，首尾接得上
func _engine() -> PackedFloat32Array:
	var s := _buf(1.0)
	var y := 0.0
	for j in range(-4000, s.size()):   # 先空跑一小段，首尾才接得平
		var t := j / float(RATE)
		var v := 0.0
		for h in [1, 2, 3, 4, 6, 8]:
			v += sin(t * 46.0 * h * TAU + h * 0.7) / pow(h, 0.8)
		v *= 0.75 + 0.25 * sin(t * 23.0 * TAU)   # 突突声
		y += (tanh(v * 1.3) - y) * 0.16
		if j >= 0:
			s[j] = y
	return s

func _emotor() -> PackedFloat32Array:
	var s := _buf(1.0)
	for i in s.size():
		var t := i / float(RATE)
		s[i] = sin(t * 110.0 * TAU) * 0.5 + sin(t * 220.0 * TAU) * 0.3 + sin(t * 663.0 * TAU) * 0.08 + sin(t * 55.0 * TAU) * 0.4
	return s

# 噪声循环：尾巴和开头交叉淡化，听不出接缝。swell = 一阵一阵的大小变化；drops = 雨点
func _noise_loop(sec: float, lp: float, drops: float, swell: float) -> PackedFloat32Array:
	var x := int(0.4 * RATE)
	var n := int(sec * RATE)
	var raw := PackedFloat32Array()
	raw.resize(n + x)
	var y := 0.0
	var z := 0.0
	for i in n + x:
		y += (randf_range(-1, 1) - y) * lp
		z += (y - z) * 0.02
		raw[i] = y - z * 0.7   # 去掉太低的
		if drops > 0.0 and randf() < 0.004:
			raw[i] += randf_range(-1, 1) * drops * 8.0
	var s := PackedFloat32Array()
	s.resize(n)
	for i in n:
		var v := raw[i]
		if i < x:
			var k := i / float(x)
			v = raw[i] * sqrt(k) + raw[n + i] * sqrt(1.0 - k)
		s[i] = v * (1.0 - swell * (0.5 + 0.5 * sin(i / float(n) * TAU + sin(i / float(n) * TAU * 2.0))))
	return s

func _bugs() -> PackedFloat32Array:
	var s := _buf(3.0)
	for c in [[0.2, 4200.0], [0.9, 3900.0], [1.35, 4200.0], [2.1, 4050.0], [2.5, 3900.0]]:
		for q in 4:
			var st := int((c[0] + q * 0.045) * RATE)
			for i in int(0.03 * RATE):
				if st + i < s.size():
					s[st + i] += sin(i / float(RATE) * c[1] * TAU) * sin(i / (0.03 * RATE) * PI) * 0.5
	return s

func _fire_loop() -> PackedFloat32Array:
	var s := _noise_loop(3.0, 0.06, 0.0, 0.3)
	for j in 34:   # 噼啪
		var st := int(randf() * 2.9 * RATE)
		var a := randf_range(0.1, 0.6)
		for i in int(0.012 * RATE):
			if st + i < s.size():
				s[st + i] += randf_range(-1, 1) * a * (1.0 - i / (0.012 * RATE))
	return s
