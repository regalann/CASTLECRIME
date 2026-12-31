class_name Stepper
extends RefCounted
## Ayakları yere basar: basılı ayak dünyada kıpırdamaz, gövde onun üstünden geçer.
## Yürürken ayaklar döngüye göre, dururken veya olduğu yerde dönerken gerektikçe tek tek adım atar.
## İki ve dört ayaklılar aynı sınıfı kullanır; yalnızca ayak yerleri ve sıraları değişir.

signal foot_down(index: int, position: Vector3)

class Foot:
	var home := Vector3.ZERO     ## Modele göre duruş yeri (y = 0)
	var offset := 0.0            ## Döngüdeki sırası, 0-1
	var at := Vector3.ZERO       ## Dünyadaki yeri (taban)
	var yaw := 0.0               ## Dünyadaki yönü
	var swing := -1.0            ## Havadaysa 0-1, basılıysa -1
	var stance := 0.0            ## Basılıyken yerde kalma süresinin geçen payı, 0-1
	var done := false            ## Bu döngüdeki adımını attı
	var from := Vector3.ZERO
	var from_yaw := 0.0
	var ground := 0.0            ## İnilecek yerin yüksekliği

	func is_down() -> bool:
		return swing < 0.0

## Dünyada bir noktanın altındaki zemini verir: func(position: Vector3) -> float
var ground_at := Callable()
## Dururken ayağın yerinden sapabileceği uzaklık (m) ve açı.
var slack := 0.10
var slack_yaw := deg_to_rad(32.0)
## Dururken atılan düzeltme adımının süresi (sn).
var step_time := 0.24
## Ayakların modele göre dönüşü: yan giderken bacaklar yola döner.
var heading := 0.0
## Kalçadan en çok bu kadar uzağa basılır (m).
var reach := 0.8

## Kare bundan uzunsa parçalara bölünür (sn). Yoksa yavaş bilgisayarda kısa bacaklı, bir karede bacağının
## yettiğinden uzağa gider: ayağı havalanmadan yer değiştirir ve fazladan adım sesi çıkarır.
const LONGEST_STEP := 1.0 / 60.0
const MOST_PARTS := 8

var feet: Array[Foot] = []
var cycle := 0.0
var _root := Transform3D.IDENTITY  # önceki karede modelin yeri

func add_foot(home: Vector3, offset: float) -> void:
	var foot := Foot.new()
	foot.home = home
	foot.offset = offset
	feet.append(foot)

## Işınlanınca veya sahneye girince: ayaklar yeni yerine konur, adım atılmaz.
func reset(root: Transform3D) -> void:
	_root = root
	for foot in feet:
		foot.at = root * foot.home
		foot.ground = _ground(foot.at)
		foot.at.y = foot.ground
		foot.yaw = root.basis.get_euler().y
		foot.swing = -1.0
		foot.stance = 0.0
		foot.done = false

## root: modelin dünyadaki yeri. frequency 0 ise yürünmüyordur.
func update(delta: float, root: Transform3D, velocity: Vector3, yaw_rate: float,
		frequency: float, share: float) -> void:
	var parts := clampi(ceili(delta / LONGEST_STEP - 0.1), 1, MOST_PARTS)
	for i in range(1, parts):
		_advance(delta / parts, _root.interpolate_with(root, float(i) / parts), velocity, yaw_rate, frequency, share)
	_advance(delta / parts, root, velocity, yaw_rate, frequency, share)
	_root = root

func _advance(delta: float, root: Transform3D, velocity: Vector3, yaw_rate: float,
		frequency: float, share: float) -> void:
	var walking := frequency > 0.0
	if walking:
		if _resting():
			_start_cycle(root, velocity, share)
		cycle = fposmod(cycle + frequency * delta, 1.0)
	var flat := Vector3(velocity.x, 0.0, velocity.z)
	var ground_time := share / frequency if walking else 0.0
	var air_time := minf((1.0 - share) / frequency, step_time * 2.0) if walking else step_time
	var root_yaw := root.basis.get_euler().y + heading
	for i in feet.size():
		var foot := feet[i]
		var phase := fposmod(cycle + foot.offset, 1.0)
		if foot.is_down():
			foot.stance = clampf(phase / share, 0.0, 1.0) if walking else 0.0
			if phase < share:
				foot.done = false
			if _should_lift(foot, root, root_yaw, walking, phase, share):
				foot.swing = 0.0
				foot.from = foot.at
				foot.from_yaw = foot.yaw
			else:
				continue
		var left := (1.0 - foot.swing) * air_time
		if walking:
			# Geç kalkan ayak, sırası gelince yerde olacak kadar hızlanır; yoksa ayaklar döngüden kopar
			# ve iki ayak üst üste basar (koşarak başlayan cüce).
			left = minf(left, (1.0 - phase) / frequency)
		foot.swing = minf(foot.swing + (1.0 - foot.swing) * delta / maxf(left, delta), 1.0)
		left = maxf(left - delta, 0.0)
		var lead := (flat * (left + ground_time * 0.5)).limit_length(reach + flat.length() * left)
		var landing := root * foot.home + lead
		if foot.swing >= 0.3 or not foot.ground:
			foot.ground = _ground(landing)
		landing.y = foot.ground
		var ease := smoothstep(0.0, 1.0, foot.swing)
		foot.at = foot.from.lerp(landing, ease)
		foot.yaw = lerp_angle(foot.from_yaw, root_yaw + yaw_rate * (left + ground_time * 0.5), ease)
		if foot.swing >= 1.0:
			foot.swing = -1.0
			foot.stance = 0.0
			foot.done = true
			foot_down.emit(i, foot.at)

func _resting() -> bool:
	for foot in feet:
		if not foot.is_down() or foot.stance > 0.0:
			return false
	return true

## Harekete en geride kalan ayak başlar. Yana giderken o taraftaki ayak başlar; öbürü önce atılsa ona dolanırdı.
func _start_cycle(root: Transform3D, velocity: Vector3, share: float) -> void:
	var first := feet[0]
	var least := INF
	for foot in feet:
		foot.done = false
		var aside := root.basis * Vector3(foot.home.x, 0.0, 0.0)
		var ahead := (foot.at - root.origin - aside * 2.0).dot(velocity)
		if ahead < least:
			least = ahead
			first = foot
	cycle = fposmod(share - first.offset, 1.0)
	# Koşarak başlayınca öbür ayağın havada geçireceği süre bitmek üzeredir. Bir karede öne sıçramasın,
	# bu adımı atlayıp yerde beklesin.
	for foot in feet:
		foot.done = foot != first and fposmod(cycle + foot.offset, 1.0) >= share

func _should_lift(foot: Foot, root: Transform3D, root_yaw: float, walking: bool, phase: float, share: float) -> bool:
	var home := root * foot.home
	var away := Vector2(foot.at.x - home.x, foot.at.z - home.z).length()
	if walking:
		return (phase >= share and not foot.done) or away > reach * 1.25
	if absf(angle_difference(foot.yaw, root_yaw)) < slack_yaw and away < slack:
		return false
	# Dururken bir adım bitmeden öbürü başlamaz.
	for other in feet:
		if not other.is_down():
			return false
	return true

func _ground(at: Vector3) -> float:
	return ground_at.call(at) if ground_at.is_valid() else at.y
