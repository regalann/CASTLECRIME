class_name BirdClips
extends RefCounted
## Kuşların kısa hareketleri. Sayıların anlamı: BirdPose. Adın başı hangi kuşun olduğunu söyler.

const BODY := BirdPose.BODY
const BODY_TURN := BirdPose.BODY_TURN
const CHEST := BirdPose.CHEST
const NECK_1 := BirdPose.NECK_1
const NECK_2 := BirdPose.NECK_2
const NECK_3 := BirdPose.NECK_3
const HEAD := BirdPose.HEAD
const BEAK := BirdPose.BEAK
const TAIL := BirdPose.TAIL
const L_WING := BirdPose.L_WING
const R_WING := BirdPose.R_WING
const FREE := BirdPose.FREE
const FACE := BirdPose.FACE

static var _made: Dictionary[StringName, PoseClip] = {}

static func find(clip_name: StringName) -> PoseClip:
	if clip_name not in _made:
		assert(BirdClips.new().has_method(clip_name), "Böyle bir hareket yok: %s" % clip_name)
		_made[clip_name] = BirdClips.new().call(clip_name)
	return _made[clip_name]

func _with(channels: Dictionary, wings: Dictionary) -> Dictionary:
	return channels.merged(wings, true)

## Kaz boynu: üç kemiğin öne eğilmesi ve hepsinin yana dönmesi.
func _neck(a: float, b: float, c: float, side := 0.0) -> Dictionary:
	return {NECK_1: Vector3(a, side, 0), NECK_2: Vector3(b, side * 0.5, 0), NECK_3: Vector3(c, side * 0.5, 0)}

# --- Kaz ---

## Boynunu dikip çevreye bakınır, sonra yerden bir iki şey gagalar.
func goose_graze() -> PoseClip:
	return PoseClip.new(6.4, true).with_fade(0.4) \
		.key(0.0, _grazing(0.0, 0.0)).key(1.9, _grazing(0.0, 0.0)).key(2.5, _grazing(1.0, 8.0)) \
		.key(2.75, _grazing(0.88, 8.0)).key(3.0, _grazing(1.0, 4.0)).key(3.3, _grazing(0.86, -8.0)) \
		.key(3.6, _grazing(1.0, -10.0)).key(3.85, _grazing(0.9, -10.0)).key(4.1, _grazing(1.0, -6.0)) \
		.key(4.9, _grazing(0.0, 0.0))

## down: 1 iken gagası yerdedir.
func _grazing(down: float, side: float) -> Dictionary:
	var out := _neck(68.0 * down, 40.0 * down, 14.0 * down, side)
	out[BODY] = Vector3(0, -0.03 * down, 0)
	out[BODY_TURN] = Vector3(16.0 * down, 0, 0)
	out[HEAD] = Vector3(52.0 * down, side, 0)
	out[BEAK] = Vector3(10.0 * down * absf(side) * 0.1, 0, 0)
	out[TAIL] = Vector3(-10.0 * down, side, 0)
	out[FACE] = Vector3(0, 0, down)
	return _with(out, BirdPose.wings(0.0))

## Mısır yerken durmadan gagalar.
func goose_eat() -> PoseClip:
	return PoseClip.new(1.1, true).with_fade(0.3) \
		.key(0.0, _grazing(1.0, 6.0)).key(0.14, _grazing(0.84, 6.0)).key(0.28, _grazing(1.0, 0.0)) \
		.key(0.42, _grazing(0.86, -6.0)).key(0.56, _grazing(1.0, -8.0)).key(0.72, _grazing(0.84, -4.0)) \
		.key(0.88, _grazing(1.0, 3.0))

## Boynunu dimdik uzatır, başını bir o yana bir bu yana çevirir.
func goose_alert() -> PoseClip:
	return PoseClip.new(2.2, true).with_fade(0.16) \
		.key(0.0, _tall(-34.0)).key(0.55, _tall(-36.0)).key(0.7, _tall(30.0)).key(1.3, _tall(34.0)) \
		.key(1.42, _tall(4.0)).key(1.95, _tall(0.0))

func _tall(look: float) -> Dictionary:
	var out := _neck(-20.0, -4.0, 12.0)
	out[BODY] = Vector3(0, -0.014, 0)
	out[BODY_TURN] = Vector3(-10, 0, 0)
	out[HEAD] = Vector3(-4, look, 0)
	out[TAIL] = Vector3(14, 0, 0)
	return _with(out, BirdPose.wings(0.06))

## Boynu yerde, kanatlar açık, gagası sonuna kadar açık koşar.
func goose_chase() -> PoseClip:
	return PoseClip.new(0.42, true).with_fade(0.2) \
		.key(0.0, _lunging(1.0, 34.0)).key(0.21, _lunging(-1.0, -10.0))

func _lunging(beat: float, flap: float) -> Dictionary:
	var out := _neck(58.0, 16.0 + beat * 3.0, -8.0, beat * 5.0)
	out[BODY_TURN] = Vector3(8, 0, 0)
	out[HEAD] = Vector3(4.0 + beat * 4.0, -beat * 4.0, 0)
	out[BEAK] = Vector3(20.0 + beat * 6.0, 0, 0)
	out[TAIL] = Vector3(-18, 0, 0)
	out[FACE] = Vector3(0.22, 0, 0)
	return _with(out, BirdPose.wings(0.85, flap, flap * 0.6))

## Yakaladığının karşısında durur: boynu yılan gibi sallanır, tıslar.
func goose_threaten() -> PoseClip:
	return PoseClip.new(1.3, true).with_fade(0.2) \
		.key(0.0, _hissing(-16.0, 10.0)).key(0.33, _hissing(0.0, 26.0)).key(0.65, _hissing(16.0, 10.0)) \
		.key(0.98, _hissing(0.0, 26.0))

func _hissing(side: float, flap: float) -> Dictionary:
	var out := _neck(46.0, 14.0, -14.0, side)
	out[BODY] = Vector3(0, -0.02, 0)
	out[BODY_TURN] = Vector3(4, 0, 0)
	out[HEAD] = Vector3(6, side * -0.6, side)
	out[BEAK] = Vector3(24, 0, 0)
	out[TAIL] = Vector3(-22, 0, 0)
	out[FACE] = Vector3(0.25, 0, 0)
	return _with(out, BirdPose.wings(0.75, flap, flap * 0.5))

## Kısa boyludan panikle kaçar: boyun geride, kanatlar deli gibi çırpar.
func goose_flee() -> PoseClip:
	return PoseClip.new(0.3, true).with_fade(0.14) \
		.key(0.0, _panicking(1.0)).key(0.15, _panicking(-1.0))

func _panicking(beat: float) -> Dictionary:
	var out := _neck(-26.0, 6.0 + beat * 5.0, 14.0, beat * 7.0)
	out[BODY] = Vector3(0, 0.02 * beat, 0)
	out[BODY_TURN] = Vector3(-14, 0, beat * 4.0)
	out[HEAD] = Vector3(-8, beat * 14.0, 0)
	out[BEAK] = Vector3(16.0 + beat * 10.0, 0, 0)
	out[TAIL] = Vector3(20, 0, 0)
	return _with(out, BirdPose.wings(1.0, 18.0 + beat * 44.0, beat * -30.0))

func goose_honk() -> PoseClip:
	return PoseClip.new(0.62).with_fade(0.07) \
		.key(0.0, _honking(-14.0, 0.0, 0.3)).key(0.13, _honking(14.0, 34.0, 0.8)) \
		.key(0.36, _honking(10.0, 30.0, 0.75)).key(0.55, _honking(0.0, 4.0, 0.4))

func _honking(ahead: float, open: float, spread: float) -> Dictionary:
	var out := _neck(ahead + 6.0, ahead * 0.6, -ahead)
	out[HEAD] = Vector3(-ahead * 0.9, 0, 0)
	out[BEAK] = Vector3(open, 0, 0)
	return _with(out, BirdPose.wings(spread, open, open * 0.5))

## Boynunu geri çekip hızla ısırır.
func goose_peck() -> PoseClip:
	return PoseClip.new(0.56).with_fade(0.06) \
		.key(0.0, _biting(-38.0, 30.0, 30.0, 6.0)).key(0.16, _biting(-44.0, 40.0, 34.0, 26.0)) \
		.key(0.25, _biting(52.0, 6.0, -14.0, 22.0)).key(0.31, _biting(56.0, 4.0, -14.0, 0.0)) \
		.key(0.48, _biting(20.0, 6.0, 0.0, 4.0))

func _biting(a: float, b: float, c: float, open: float) -> Dictionary:
	var out := _neck(a, b, c)
	out[HEAD] = Vector3(8, 0, 0)
	out[BEAK] = Vector3(open, 0, 0)
	out[BODY_TURN] = Vector3(a * 0.18, 0, 0)
	return _with(out, BirdPose.wings(0.8, 24.0 - a * 0.3, 0.0))

# --- Penguen ---

## Kanatları iki yanda, dengesini tutarak yürür.
func penguin_follow() -> PoseClip:
	return PoseClip.new(0.8, true).with_fade(0.25) \
		.key(0.0, _with({HEAD: Vector3(-14, 0, 6)}, _flippers(0.45, 8.0, -4.0))) \
		.key(0.4, _with({HEAD: Vector3(-14, 0, -6)}, _flippers(0.45, -4.0, 8.0)))

func _flippers(spread: float, left: float, right: float) -> Dictionary:
	return {L_WING: Vector3(spread, left, left), R_WING: Vector3(spread, right, right)}

## Annesinin dibinde durmuş, hayran hayran yukarı bakar; arada kanat çırpar.
func penguin_adore() -> PoseClip:
	return PoseClip.new(3.0, true).with_fade(0.3) \
		.key(0.0, _adoring(0.12, 0.0, -7.0)).key(1.2, _adoring(0.12, 0.0, 7.0)) \
		.key(1.5, _adoring(0.7, 20.0, 5.0)).key(1.65, _adoring(0.6, -14.0, 4.0)).key(1.8, _adoring(0.7, 20.0, 3.0)) \
		.key(1.95, _adoring(0.6, -14.0, 0.0)).key(2.2, _adoring(0.12, 0.0, -4.0))

func _adoring(spread: float, up: float, lean: float) -> Dictionary:
	return _with({HEAD: Vector3(-22, 0, lean), BODY_TURN: Vector3(-4, 0, lean * 0.4), BEAK: Vector3(spread * 14.0, 0, 0)},
			_flippers(spread, up, up))

## İki anne de aynı boyda: bir ona bir buna bakar, sonra omuz silker.
func penguin_confused() -> PoseClip:
	return PoseClip.new(3.4, true).with_fade(0.2) \
		.key(0.0, _puzzled(52.0, 0.0, 0.05)).key(0.55, _puzzled(54.0, 10.0, 0.05)) \
		.key(0.72, _puzzled(-52.0, 0.0, 0.05)).key(1.25, _puzzled(-54.0, -10.0, 0.05)) \
		.key(1.42, _puzzled(48.0, 0.0, 0.05)).key(1.75, _puzzled(50.0, 0.0, 0.1)) \
		.key(2.0, _puzzled(0.0, 22.0, 0.75)).key(2.7, _puzzled(0.0, 24.0, 0.7)).key(3.0, _puzzled(20.0, 4.0, 0.1))

func _puzzled(look: float, tilt: float, shrug: float) -> Dictionary:
	return _with({
		HEAD: Vector3(-10, look, tilt), CHEST: Vector3(0, look * 0.12, 0),
		BODY: Vector3(0, shrug * 0.012, 0), FACE: Vector3(0, 0, 1),
	}, _flippers(shrug, shrug * 18.0, shrug * 18.0))

## Balığı havaya atıp yutar.
func penguin_eat() -> PoseClip:
	return PoseClip.new(1.9, true).with_fade(0.25) \
		.key(0.0, _gulping(34.0, 26.0, 0.1)).key(0.3, _gulping(52.0, 6.0, 0.1)).key(0.65, _gulping(-52.0, 34.0, 0.55)) \
		.key(0.85, _gulping(-58.0, 8.0, 0.6)).key(1.0, _gulping(-50.0, 24.0, 0.6)).key(1.15, _gulping(-56.0, 0.0, 0.5)) \
		.key(1.55, _gulping(0.0, 0.0, 0.1))

func _gulping(nod: float, open: float, spread: float) -> Dictionary:
	return _with({
		HEAD: Vector3(nod, 0, 0), BODY_TURN: Vector3(nod * 0.35, 0, 0), BEAK: Vector3(open, 0, 0),
		FACE: Vector3(0.7 if nod < -40.0 else 0.0, 0, 1),
	}, _flippers(spread, spread * 14.0, spread * 14.0))

func penguin_honk() -> PoseClip:
	return PoseClip.new(0.75).with_fade(0.1) \
		.key(0.0, _with({HEAD: Vector3(6, 0, 0), BEAK: Vector3.ZERO}, _flippers(0.2, 0, 0))) \
		.key(0.18, _with({HEAD: Vector3(-44, 0, 0), BEAK: Vector3(32, 0, 0)}, _flippers(0.8, 6, 6))) \
		.key(0.42, _with({HEAD: Vector3(-40, 0, 0), BEAK: Vector3(26, 0, 0)}, _flippers(0.7, -8, -8))) \
		.key(0.65, _with({HEAD: Vector3(0, 0, 0), BEAK: Vector3(2, 0, 0)}, _flippers(0.2, 0, 0)))

# --- Papağan ---

## Tüneğinde sallanır, göğsünü gagalayıp tüylerini kabartır.
func parrot_idle() -> PoseClip:
	return PoseClip.new(6.0, true).with_fade(0.3) \
		.key(0.0, _perched(0.0, 0.0, 0.0)).key(1.1, _perched(0.0, 5.0, 0.0)).key(2.2, _perched(0.0, -5.0, 0.0)) \
		.key(2.6, _perched(1.0, -8.0, 0.1)).key(2.8, _perched(0.8, -8.0, 0.1)).key(3.0, _perched(1.0, -6.0, 0.1)) \
		.key(3.2, _perched(0.8, -6.0, 0.1)).key(3.6, _perched(0.0, 0.0, 0.0)).key(3.9, _perched(0.0, 0.0, 0.3)) \
		.key(4.0, _perched(0.0, 4.0, 0.15)).key(4.1, _perched(0.0, -4.0, 0.3)).key(4.3, _perched(0.0, 0.0, 0.0))

func _perched(preen: float, lean: float, puff: float) -> Dictionary:
	return _with({
		BODY: Vector3(lean * 0.0012, 0, 0), BODY_TURN: Vector3(6.0 * preen, 0, -lean),
		HEAD: Vector3(58.0 * preen, -46.0 * preen, lean * 0.5), TAIL: Vector3(8.0 * preen, lean, 0),
		FACE: Vector3(0.6 * preen, 0, preen), NECK_1: Vector3(14.0 * preen, -12.0 * preen, 0),
	}, BirdPose.wings(puff, puff * 30.0, 0.0))

## Donup kalır, başını yana yatırıp kulak kesilir; öbür yana yatırır.
func parrot_listen() -> PoseClip:
	return PoseClip.new(2.4, true).with_fade(0.14) \
		.key(0.0, _tilted(34.0)).key(1.0, _tilted(38.0)).key(1.15, _tilted(-32.0)).key(2.2, _tilted(-36.0))

func _tilted(tilt: float) -> Dictionary:
	return _with({
		BODY_TURN: Vector3(14, 0, 0), CHEST: Vector3(6, 0, 0), HEAD: Vector3(6, tilt * 0.5, tilt),
		TAIL: Vector3(-16, 0, 0), BEAK: Vector3(3, 0, 0), FACE: Vector3(0, 0, 0.6),
	}, BirdPose.wings(0.0))

## Duyduğunu bağıra bağıra tekrarlar.
func parrot_repeat() -> PoseClip:
	return PoseClip.new(0.72, true).with_fade(0.12) \
		.key(0.0, _shouting(4.0, 0.8, 34.0)).key(0.12, _shouting(26.0, 0.9, -8.0)).key(0.24, _shouting(8.0, 0.8, 30.0)) \
		.key(0.38, _shouting(30.0, 0.95, -12.0)).key(0.52, _shouting(6.0, 0.8, 30.0)).key(0.62, _shouting(22.0, 0.9, 0.0))

func _shouting(open: float, spread: float, flap: float) -> Dictionary:
	return _with({
		BODY: Vector3(0, open * 0.0008, 0), BODY_TURN: Vector3(-8.0 + open * 0.4, 0, 0),
		HEAD: Vector3(-24.0 + open * 0.5, 0, 0), BEAK: Vector3(open, 0, 0), TAIL: Vector3(18, 0, 0),
		FACE: Vector3(0, 0, 0.7),
	}, BirdPose.wings(spread, flap, flap * 0.5))

func parrot_eat() -> PoseClip:
	return PoseClip.new(0.9, true).with_fade(0.2) \
		.key(0.0, _nibbling(1.0, 0.0)).key(0.15, _nibbling(0.85, 18.0)).key(0.3, _nibbling(1.0, 0.0)) \
		.key(0.45, _nibbling(0.8, 16.0)).key(0.6, _nibbling(0.95, 2.0)).key(0.75, _nibbling(0.85, 14.0))

func _nibbling(down: float, open: float) -> Dictionary:
	return _with({
		BODY_TURN: Vector3(38.0 * down, 0, 0), CHEST: Vector3(14.0 * down, 0, 0), NECK_1: Vector3(12.0 * down, 0, 0),
		HEAD: Vector3(84.0 * down, 0, 0), BEAK: Vector3(open, 0, 0), TAIL: Vector3(-10, 0, 0), FACE: Vector3(0.2, 0, 1),
	}, BirdPose.wings(0.08))

## Örtünün altında geceyi sanıp uyur.
func parrot_sleep() -> PoseClip:
	return PoseClip.new(3.4, true).with_fade(0.5) \
		.key(0.0, _dozing(0.0)).key(1.7, _dozing(1.0))

func _dozing(breath: float) -> Dictionary:
	return _with({
		BODY: Vector3(0, -0.014 + 0.003 * breath, 0), BODY_TURN: Vector3(4, 0, 0), CHEST: Vector3(4.0 - 2.0 * breath, 0, 0),
		HEAD: Vector3(30.0 - 3.0 * breath, 26, 8), NECK_1: Vector3(14, 6, 0), FACE: Vector3(1, 0, 1),
	}, BirdPose.wings(0.04 + 0.03 * breath))

# --- Guguk kuşu ---

## Kapağın aralığından bir sağa bir sola bakar.
func cuckoo_peek() -> PoseClip:
	return PoseClip.new(0.9, true).with_fade(0.1) \
		.key(0.0, _with({BODY_TURN: Vector3(10, 0, 0), HEAD: Vector3(4, 42, 0)}, BirdPose.wings(0))) \
		.key(0.38, _with({BODY_TURN: Vector3(10, 0, 0), HEAD: Vector3(4, 40, 8)}, BirdPose.wings(0))) \
		.key(0.48, _with({BODY_TURN: Vector3(10, 0, 0), HEAD: Vector3(4, -42, 0)}, BirdPose.wings(0))) \
		.key(0.82, _with({BODY_TURN: Vector3(10, 0, 0), HEAD: Vector3(4, -40, -8)}, BirdPose.wings(0)))

## "Gu-guk!" Bir ötüş iki hecedir; ikincisinde öne yatar.
func cuckoo_call() -> PoseClip:
	return PoseClip.new(0.75, true).with_fade(0.06) \
		.key(0.0, _calling(-6.0, 4.0, 0.7, 0.0)).key(0.1, _calling(-20.0, 34.0, 1.0, 46.0)) \
		.key(0.24, _calling(-8.0, 6.0, 0.8, -10.0)).key(0.36, _calling(20.0, 40.0, 1.0, 40.0)) \
		.key(0.56, _calling(16.0, 30.0, 0.9, -16.0)).key(0.68, _calling(0.0, 6.0, 0.7, 4.0))

func _calling(lean: float, open: float, spread: float, flap: float) -> Dictionary:
	return _with({
		BODY_TURN: Vector3(lean, 0, 0), HEAD: Vector3(lean * 0.5 - 10.0, 0, 0), BEAK: Vector3(open, 0, 0),
		TAIL: Vector3(-lean, 0, 0), FACE: Vector3(0, 0, 1),
	}, BirdPose.wings(spread, flap, flap * 0.5))

## Kapağı tutan ele içeriden kafa atar.
func cuckoo_push() -> PoseClip:
	return PoseClip.new(0.5, true).with_fade(0.08) \
		.key(0.0, _with({BODY: Vector3(0, 0, -0.05), BODY_TURN: Vector3(-10, 0, 0), HEAD: Vector3(10, 0, 0), FACE: Vector3(0.3, 0, 1)}, BirdPose.wings(0.2, 20))) \
		.key(0.16, _with({BODY: Vector3(0, 0, -0.05), BODY_TURN: Vector3(24, 0, 0), HEAD: Vector3(38, 0, 0), FACE: Vector3(1, 0, 1)}, BirdPose.wings(0.4, 50))) \
		.key(0.26, _with({BODY: Vector3(0, 0, -0.05), BODY_TURN: Vector3(20, 0, 6), HEAD: Vector3(34, 0, 10), FACE: Vector3(1, 0, 1)}, BirdPose.wings(0.4, 40)))
