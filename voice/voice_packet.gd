class_name VoicePacket
extends RefCounted
## Ağdan geçen ses paketi: [bayrak:1][sıra:2][şiddet:1][erim:1][ses bloğu].
## İkisi de perde değişmeden önce konuşanın makinesinde ölçülür. Şiddet gürültüyü, erim sesin ne kadar uzaktan
## duyulduğunu belirler; erim ilk hecede hemen açılır, hece aralarında kapanmaz.

const HEADER_SIZE := 5
const FLAG_START := 1   # konuşmanın ilk paketi
const FLAG_END := 2     # konuşma bitti; ses verisi taşımaz
const MAX_SIZE := 600   # daha büyüğü bozuk ya da kötü niyetlidir
const MAX_LOUDNESS := Tuning.VOICE_SHOUT
## Bu kadar süre paketi gelmeyen susmuştur: FLAG_END kaybolabilir, uzaklaşan kişiden de paket gelmez.
const SILENCE_MSEC := 400

static func encode(flags: int, sequence: int, loudness: float, reach: float, audio: PackedByteArray) -> PackedByteArray:
	var packet := PackedByteArray()
	packet.resize(HEADER_SIZE)
	packet.encode_u8(0, flags)
	packet.encode_u16(1, sequence & 0xFFFF)
	packet.encode_u8(3, _to_byte(loudness))
	packet.encode_u8(4, _to_byte(reach))
	packet.append_array(audio)
	return packet

## Bozuk pakette boş sözlük döner. Ses verisi HEADER_SIZE'dan başlar.
static func decode(packet: PackedByteArray) -> Dictionary:
	if packet.size() < HEADER_SIZE or packet.size() > MAX_SIZE:
		return {}
	var flags := packet.decode_u8(0)
	if flags > (FLAG_START | FLAG_END) or (flags & FLAG_END == 0 and packet.size() == HEADER_SIZE):
		return {}
	return {
		"flags": flags,
		"sequence": packet.decode_u16(1),
		"loudness": _from_byte(packet.decode_u8(3)),
		"reach": _from_byte(packet.decode_u8(4)),
	}

## Karekök, fısıltı gibi küçük değerlere daha çok basamak bırakır.
static func _to_byte(loudness: float) -> int:
	return roundi(sqrt(clampf(loudness / MAX_LOUDNESS, 0.0, 1.0)) * 255.0)

static func _from_byte(value: int) -> float:
	return pow(value / 255.0, 2.0) * MAX_LOUDNESS

## İki sıra numarası arasındaki ileri fark; 65535'ten 0'a dönüşü hesaba katar. Geç gelen eksi çıkar.
static func sequence_gap(from: int, to: int) -> int:
	var gap := (to - from) & 0xFFFF
	return gap - 0x10000 if gap >= 0x8000 else gap
