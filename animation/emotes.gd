class_name Emotes
extends RefCounted
## Hırsızların kışkırtıcı hareketleri. Adları, sırası ve kuralı burada; duruşları HumanClips'te aynı adla durur.
## İstek EventBus.emote_requested ile çıkar, host kabul ederse player_emoted ile herkes görür.
## Büyük eşya taşıyan yapamaz (kararı host verir); küçük eşya tutan öteki eliyle yapar.

## Çarktaki sıra: tepeden başlar, saat yönünde gider. Ekrandaki adı text_key() ile bulunur.
const ALL: Array[StringName] = [
	&"middle_finger", &"nose_thumb", &"twerk", &"fig", &"chicken", &"slow_clap", &"loser", &"come_on",
]
## Kaç saniye sürdüğü. Burada olmayan, bırakılana ya da kesilene kadar sürer.
const SECONDS: Dictionary[StringName, float] = {
	&"middle_finger": 2.4, &"nose_thumb": 2.8, &"fig": 2.4,
	&"slow_clap": 3.6, &"loser": 2.6, &"come_on": 2.6,
}
## Bütün gövdeyle yapılanlar yürüyünce ve zıplayınca biter; ötekiler koşarken de yapılır.
## Kendi gözünden görünmedikleri için kamera bunlarda oyuncunun dışına çıkar.
const WHOLE_BODY: Array[StringName] = [&"twerk", &"chicken"]

static func text_key(emote: StringName) -> StringName:
	return StringName("emote_%s" % emote)
