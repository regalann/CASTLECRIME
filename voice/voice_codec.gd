class_name VoiceCodec
extends RefCounted
## IMA ADPCM: örnek başına 4 bit. Eklenti istemez, her platformda aynı çalışır.
## Her blok kendi başına çözülür; kaybolan paket sonrakileri bozmaz.
## Blok: [ilk örnek:2][adım sırası:1][veri]. Başka bir sıkıştırmaya geçmek için yalnızca bu dosya değişir.

const SAMPLE_RATE := 24000
const BLOCK := 480          # 20 ms
const HEADER := 3
const BLOCK_BYTES := HEADER + BLOCK / 2

const INDEX_STEP: PackedInt32Array = [-1, -1, -1, -1, 2, 4, 6, 8]
const STEPS: PackedInt32Array = [
	7, 8, 9, 10, 11, 12, 13, 14, 16, 17, 19, 21, 23, 25, 28, 31, 34, 37, 41, 45, 50, 55, 60, 66,
	73, 80, 88, 97, 107, 118, 130, 143, 157, 173, 190, 209, 230, 253, 279, 307, 337, 371, 408,
	449, 494, 544, 598, 658, 724, 796, 876, 963, 1060, 1166, 1282, 1411, 1552, 1707, 1878, 2066,
	2272, 2499, 2749, 3024, 3327, 3660, 4026, 4428, 4871, 5358, 5894, 6484, 7132, 7845, 8630,
	9493, 10442, 11487, 12635, 13899, 15289, 16818, 18500, 20350, 22385, 24623, 27086, 29794, 32767]

var _predictor := 0
var _index := 0

func reset() -> void:
	_predictor = 0
	_index = 0

func encode(samples: PackedFloat32Array) -> PackedByteArray:
	var steps := STEPS
	var index_step := INDEX_STEP
	var predictor := _predictor
	var index := _index
	var out := PackedByteArray()
	out.resize(HEADER + samples.size() / 2)
	out.encode_s16(0, predictor)
	out.encode_u8(2, index)
	var low := 0
	for i in samples.size():
		var step := steps[index]
		var diff := clampi(int(samples[i] * 32767.0), -32768, 32767) - predictor
		var sign_bit := 0
		if diff < 0:
			sign_bit = 8
			diff = -diff
		var code := mini((diff << 2) / step, 7)
		var delta := ((2 * code + 1) * step) >> 3
		predictor = clampi(predictor - delta if sign_bit else predictor + delta, -32768, 32767)
		index = clampi(index + index_step[code], 0, 88)
		if i & 1:
			out[HEADER + (i >> 1)] = low | ((code | sign_bit) << 4)
		else:
			low = code | sign_bit
	_predictor = predictor
	_index = index
	return out

## `from`: paketin içinde bloğun başladığı bayt.
static func decode(data: PackedByteArray, from: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	if data.size() - from < HEADER or data[from + 2] > 88:
		return out
	var steps := STEPS
	var index_step := INDEX_STEP
	var predictor := data.decode_s16(from)
	var index := data[from + 2]
	out.resize((data.size() - from - HEADER) * 2)
	var at := 0
	for b in range(from + HEADER, data.size()):
		var byte := data[b]
		for code: int in [byte & 15, byte >> 4]:
			var delta := ((2 * (code & 7) + 1) * steps[index]) >> 3
			predictor = clampi(predictor - delta if code & 8 else predictor + delta, -32768, 32767)
			index = clampi(index + index_step[code & 7], 0, 88)
			out[at] = predictor / 32768.0
			at += 1
	return out
