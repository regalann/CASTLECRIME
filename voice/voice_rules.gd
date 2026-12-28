class_name VoiceRules
extends RefCounted
## Uzak/yakın ses ve konuşma şiddeti hesapları. Durum tutmaz.
## Denge sayıları Tuning'den gelir; buradakiler yalnızca ses tekniğine aittir.

## Mikrofon düzeyinin (dBFS, RMS) Tuning şiddetlerine karşılığı.
const DB_WHISPER := -45.0
const DB_NORMAL := -28.0
const DB_SHOUT := -12.0

# Mikrofon ayarı
const MIN_SPEECH_DB := -65.0        # bundan kısık en yüksek ses konuşma değildir
const MIN_SPEECH_RISE := 10.0       # konuşma ortamdan en az bu kadar yüksektir
const MAX_GAIN := 30.0

const FULL_VOLUME_DISTANCE := 1.5   # m; bundan yakında ses tamdır
const MIN_RANGE := 5.0              # m; fısıltı bile yanındakine ulaşır
const MAX_RANGE := 45.0             # m; bağırma şatonun tamamını kaplamaz
const EDGE_FADE := 0.25             # menzilin son çeyreğinde ses sıfıra iner
const SILENT_DB := -80.0

const CLEAR_CUTOFF := 16000.0       # Hz, yakındaki açık ses
const FAR_CUTOFF := 2500.0          # Hz, menzilin ucundaki boğuk ses
const WALL_CUTOFF_MULT := 0.35      # her duvar tizleri bu oranda keser
const WALL_DB := -7.0               # her duvarın kıstığı ses
const MIN_CUTOFF := 350.0
const MAX_WALLS := 3

# Cüce ve dev sesi: perde bu aralığın dışına çıkınca formantlar onu ancak kısmen izler.
# Formantlar yaklaşık 0,6 katın altına ya da 2,8 katın üstüne kayınca ünlü tanıma yarıya düşüyor
# (Smith ve ark. 2005, JASA 117, s. 305); sınıra yaklaşmamak için aralık dar tutulur.
const FORMANT_LOW := 0.70
const FORMANT_HIGH := 1.45
const FORMANT_FOLLOW := 0.1         # aralığın dışında perdenin üssü

## Perde oranına karşılık formant (ağız boşluğu) oranı. Normal boylarda ikisi aynıdır.
static func formant_ratio(pitch: float) -> float:
	if pitch < FORMANT_LOW:
		return FORMANT_LOW * pow(pitch / FORMANT_LOW, FORMANT_FOLLOW)
	if pitch > FORMANT_HIGH:
		return FORMANT_HIGH * pow(pitch / FORMANT_HIGH, FORMANT_FOLLOW)
	return pitch

## Mikrofon düzeyinden bir saniyelik konuşma şiddeti (Tuning.VOICE_*).
## Aradaki değerler oranla geçer; fısıltının çok altı 0'dır.
static func loudness_from_db(db: float) -> float:
	if db < DB_WHISPER - 6.0:
		return 0.0
	if db <= DB_NORMAL:
		var t := clampf(inverse_lerp(DB_WHISPER, DB_NORMAL, db), 0.0, 1.0)
		return Tuning.VOICE_WHISPER * pow(Tuning.VOICE_NORMAL / Tuning.VOICE_WHISPER, t)
	var u := clampf(inverse_lerp(DB_NORMAL, DB_SHOUT, db), 0.0, 1.0)
	return Tuning.VOICE_NORMAL * pow(Tuning.VOICE_SHOUT / Tuning.VOICE_NORMAL, u)

## Normal konuşurken ölçülen blok düzeylerinden (dBFS) mikrofon kazancı (dB).
## Böylece kısık mikrofonlu oyuncu da normal konuşunca normal sayılır. Konuşma yoksa NAN döner.
static func gain_from_levels(levels: PackedFloat32Array) -> float:
	if levels.is_empty():
		return NAN
	var sorted := levels.duplicate()
	sorted.sort()
	var top := sorted[-1]
	var floor_db := sorted[sorted.size() / 10]
	if top < MIN_SPEECH_DB or top - floor_db < MIN_SPEECH_RISE:
		return NAN
	var power := 0.0
	var count := 0
	for db in sorted:
		if db > top - MIN_SPEECH_RISE * 2.0:   # kelime araları ortalamayı düşürmesin
			power += db_to_linear(db) ** 2
			count += 1
	return clampf(DB_NORMAL - linear_to_db(sqrt(power / count)), -MAX_GAIN, MAX_GAIN)

## Sesin duyulduğu en uzak mesafe. Kedinin duyma yarıçapıyla aynı kuraldan gelir:
## arkadaşın seni uzaktan duyuyorsa kedi de duyar.
static func audible_range(loudness: float) -> float:
	return clampf(NoiseRules.hear_radius(loudness), MIN_RANGE, MAX_RANGE)

## Mesafeye göre ses düzeyi (dB). Yakında 0, menzilin dışında SILENT_DB.
static func distance_db(distance: float, voice_range: float) -> float:
	if distance >= voice_range:
		return SILENT_DB
	var gain := FULL_VOLUME_DISTANCE / maxf(distance, FULL_VOLUME_DISTANCE)
	var fade_from := voice_range * (1.0 - EDGE_FADE)
	if distance > fade_from:
		gain *= 1.0 - (distance - fade_from) / (voice_range - fade_from)
	return maxf(linear_to_db(gain), SILENT_DB)

## Mesafe ve aradaki duvar sayısına göre alçak geçiren süzgecin sınırı (Hz).
static func cutoff_hz(distance: float, voice_range: float, walls: int) -> float:
	var t := clampf(distance / voice_range, 0.0, 1.0)
	var hz := CLEAR_CUTOFF * pow(FAR_CUTOFF / CLEAR_CUTOFF, t)
	return maxf(hz * pow(WALL_CUTOFF_MULT, mini(walls, MAX_WALLS)), MIN_CUTOFF)

static func volume_db(distance: float, voice_range: float, walls: int) -> float:
	return maxf(distance_db(distance, voice_range) + WALL_DB * mini(walls, MAX_WALLS), SILENT_DB)
