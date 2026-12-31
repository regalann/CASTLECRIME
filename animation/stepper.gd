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
	var twist := Vector2(-MOST_TWIST, MOST_TWIST)  ## Gövdeye göre en az ve en çok dönüşü (rad)
	var aside := Vector3.ZERO    ## Öbür bacağa dolanmamak için kendi yanına kaydığı yol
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
## Kalçanın daha döneceği açı (rad). Havadaki ayak, dönüş bittiğinde duracağı yere basar.
var turning := 0.0
## İki ayaklının havadaki ayağı, öbür ayağın yanından en az bu kadar açıktan geçer (m). Dört ayaklıda 0: denetlenmez.
var apart := 0.0
## Kalçadan en çok bu kadar uzağa basılır (m).
var reach := 0.8
## Basılı ayak yerinden en çok bu kadar uzakta kalır (m); gövde daha hızlı uzaklaşırsa ayak yerde sürünür.
var stretch := INF

## Gövde, basılı ayaktan en çok bu kadar öteye döner. Fazlasında ayak ucunda döner; yoksa diz burkulur.
const MOST_TWIST := deg_to_rad(42.0)

## Kare bundan uzunsa parçalara bölünür (sn). Yoksa yavaş bilgisayarda kısa bacaklı, bir karede bacağının
## yettiğinden uzağa gider: ayağı havalanmadan yer değiştirir ve fazladan adım sesi çıkarır.
const LONGEST_STEP := 1.0 / 60.0
const MOST_PARTS := 8

var feet: Array[Foot] = []
var cycle := 0.0
var _root := Transform3D.IDENTITY  # önceki karede modelin yeri
var _pace := 0.0                   # önceki karede yatay hızın büyüklüğü
var _setting_off := false          # duruyordu, hızlanıyor
var _way := Vector3.ZERO           # önceki karede yatay hız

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

## Havadan inince: ayak, bacağın o anda durduğu yere basar.
func land(index: int, at: Vector3, yaw: float) -> void:
	var foot := feet[index]
	foot.ground = _ground(at)
	foot.at = Vector3(at.x, foot.ground, at.z)
	foot.yaw = yaw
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
	var flat := Vector3(velocity.x, 0.0, velocity.z)
	if walking:
		if _resting():
			_start_cycle(root, velocity, share)
		elif flat.dot(_way) <= 0.0:
			_turn_back(root, flat, share, flat.length() * share / frequency)
		cycle = fposmod(cycle + frequency * delta, 1.0)
	_way = flat if walking else Vector3.ZERO
	_setting_off = not walking and flat.length() > _pace + 0.01
	_pace = flat.length()
	var ground_time := share / frequency if walking else 0.0
	# Olduğu yerde hızlı dönen, ayaklarını da hızlı toplar.
	var air_time := minf((1.0 - share) / frequency, step_time * 2.0) if walking else step_time / (1.0 + absf(yaw_rate) * 0.25)
	var root_yaw := root.basis.get_euler().y + heading
	for i in feet.size():
		var foot := feet[i]
		var phase := fposmod(cycle + foot.offset, 1.0)
		if foot.is_down():
			_hold_joints(foot, root, root_yaw, walking)
			foot.stance = clampf(phase / share, 0.0, 1.0) if walking else 0.0
			if phase < share:
				foot.done = false
			if _should_lift(foot, root, root_yaw, walking, phase, share):
				foot.swing = 0.0
				foot.from = foot.at
				foot.aside = Vector3.ZERO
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
		var landing := root * foot.home.rotated(Vector3.UP, turning) + lead
		if foot.swing >= 0.3 or not foot.ground:
			foot.ground = _ground(landing)
		landing.y = foot.ground
		var ease := smoothstep(0.0, 1.0, foot.swing)
		foot.at = foot.from.lerp(landing, ease)
		foot.aside = foot.aside.lerp(_own_side(foot, root, foot.at, flat) if walking and apart > 0.0 else Vector3.ZERO, 1.0 - exp(-20.0 * delta))
		foot.at += foot.aside
		foot.yaw = lerp_angle(foot.from_yaw, root_yaw + turning + clampf(yaw_rate * (left + ground_time * 0.5), -MOST_TWIST, MOST_TWIST) * 0.8, ease)
		foot.yaw = root_yaw + clampf(angle_difference(root_yaw, foot.yaw), foot.twist.x, foot.twist.y)
		if foot.swing >= 1.0:
			foot.swing = -1.0
			foot.stance = 0.0
			foot.done = not walking or phase < share or phase > lerpf(share, 1.0, 0.5)
			foot_down.emit(i, foot.at)

## Basılı ayak, bacağın dönebildiğinden ve yetişebildiğinden öteye bırakılmaz.
func _hold_joints(foot: Foot, root: Transform3D, root_yaw: float, walking: bool) -> void:
	var twist := angle_difference(root_yaw, foot.yaw)
	var over := twist - (clampf(twist, foot.twist.x, foot.twist.y) if walking else clampf(twist, -MOST_TWIST, MOST_TWIST))
	if over != 0.0:
		foot.yaw -= over
		if not walking:
			foot.at = root.origin + (foot.at - root.origin).rotated(Vector3.UP, -over)
	var home := root * foot.home
	var away := Vector3(foot.at.x - home.x, 0.0, foot.at.z - home.z)
	foot.at -= away - away.limit_length(stretch)

## Gövde birden geri döndü ya da adımı bitmeden yeniden yürüdü. Döngü ayakların durduğu yere uydurulur: geride kalan
## basılı ayak sıradaki adımı atar, havadaki ayak geldiği yere döner. Yoksa bacaklar açılıp birbirine dolanır.
func _turn_back(root: Transform3D, flat: Vector3, share: float, travel: float) -> void:
	var latest := -INF
	for foot in feet:
		if foot.is_down():
			var behind := (root * foot.home - foot.at).dot(flat.normalized()) / maxf(travel, 0.01)
			if behind > latest:
				latest = behind
				cycle = fposmod(clampf(behind + 0.5, 0.0, 1.0) * share - foot.offset, 1.0)
	for foot in feet:
		if foot.is_down():
			# Havada geçireceği sürenin yarısından azı kaldıysa öne sıçramaz, bu adımı atlar.
			foot.done = fposmod(cycle + foot.offset, 1.0) > lerpf(share, 1.0, 0.5)
			continue
		var phase := fposmod(cycle + foot.offset, 1.0)
		foot.swing = clampf((phase - share) / (1.0 - share), 0.0, 0.8) if phase >= share * 0.7 else 0.8
		var ease := smoothstep(0.0, 1.0, foot.swing)
		var landing := root * foot.home + flat.limit_length(reach) * 0.2
		foot.from = (foot.at - foot.aside - landing * ease) / (1.0 - ease)
		foot.from_yaw = foot.yaw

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
		return (phase >= share and not foot.done) or away > reach * 1.25 or (away > reach * 0.57 and _braced(foot, root))
	# Yürümeye başlayan durduğu yeri düzeltmez; ilk adımını doğru ayakla atar.
	if _setting_off or (absf(angle_difference(foot.yaw, root_yaw)) < slack_yaw and away < slack):
		return false
	# Dururken bir adım bitmeden öbürü başlamaz.
	for other in feet:
		if not other.is_down():
			return false
	return true

## Fren yaparken arkada kalan ayak sırasını beklemez: öndeki basıyorsa toplanır, yoksa bacaklar açılır ve gövde çöker.
func _braced(foot: Foot, root: Transform3D) -> bool:
	if (foot.at - root * foot.home).dot(_way) >= 0.0:
		return false
	for other in feet:
		if other != foot and (not other.is_down() or (other.at - root * other.home).dot(_way) < 0.0):
			return false
	return true

## Havadaki ayağın, öbür bacağa dolanmasın diye kendi yanına kayacağı yol. Yan, gidilen yola dik ölçülür;
## kalçaya dik yürüyende (yan adım) kalçaya göre.
func _own_side(foot: Foot, root: Transform3D, at: Vector3, flat: Vector3) -> Vector3:
	var side := (root.basis * foot.home).normalized()
	var way := flat.normalized()
	var along := side.dot(way)
	side = (side - way * along * smoothstep(1.0, 0.6, absf(along))).normalized()
	for other in feet:
		if other != foot and (other.is_down() or other.swing > foot.swing):
			return side * maxf(apart - (at - other.at).dot(side), 0.0)
	return Vector3.ZERO

func _ground(at: Vector3) -> float:
	return ground_at.call(at) if ground_at.is_valid() else at.y
