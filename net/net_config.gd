class_name NetConfig
extends RefCounted
## Ağ katmanının teknik sayıları. Oyun dengesi burada değil, Tuning'dedir.

## Paket biçimi değişince artır; farklı sürümler birbirine bağlanamaz.
const PROTOCOL_VERSION := 1
const DEFAULT_PORT := 24565
const MAX_NAME_LENGTH := 16
const MAX_HELLO_BYTES := 1024        # odaya girerken tanıtılan ad ve kimlik bundan uzun olamaz
## Valve'ın herkese açık deneme numarası (Spacewar). Oyun Steam'e kaydedilince kendi numarası yazılır.
const STEAM_APP_ID := 480

const JOIN_TIMEOUT := 10.0           # sn, istemci bu sürede giremezse vazgeçer
const GHOST_AFTER := 2.0             # sn, bu kadar susanın yerine kendisi geri gelebilir
const SILENCE_LIMIT := 10.0          # sn, hareket paketi bu kadar kesilen düşer
# Henüz gövdesi olmayan, bu yüzden hareket göndermeyen oyuncu için. Deneme sayısını azaltma: uzaktaki ve
# paketi kaybolan arkadaşın birkaç cevabı rastlantıyla art arda kaybolur, sağlamken düşürülür.
const PEER_TIMEOUT_MIN_MS := 5000
const PEER_TIMEOUT_MAX_MS := 15000
const PEER_TIMEOUT_TRIES := 32       # 2'nin kuvveti; 32 = art arda altı cevapsız deneme

const MOVE_SEND_RATE := 30.0         # /sn
const ITEM_SEND_RATE := 20.0         # /sn
const ITEM_SMOOTHING := 18.0         # büyükse istemcide eşya yerine daha çabuk gider
const ITEM_SNAP_DISTANCE := 2.0      # m, bundan uzağa süzülmez, atlar
const INTERPOLATION_DELAY_MS := 100.0  # uzaktaki oyuncular bu kadar geriden çizilir
const EXTRAPOLATION_MS := 80.0       # paket gecikirse en çok bu kadar aynı hızla yürütülür

# Host'un hareket denetimi
const SPEED_TOLERANCE := 1.25        # izin verilen hız = koşma hızı x boy çarpanı x bu
const PUSH_REACH := 3.0              # m, istemci bundan uzaktaki eşyayı itemez
const SPEED_BUDGET_TIME := 1.0       # sn, takılan bağlantının biriktirebileceği hareket
const MAX_RISE_SPEED := 8.0          # m/sn
const PUSH_FADE := 4.0               # m/sn², rüzgâr dinince payı bu hızla azalır

# Kanallar: biri tıkanınca öteki beklemesin. 0 oturum ve olaylar içindir.
const CHANNEL_MOVE := 1
const CHANNEL_ITEM := 2
# 3. kanal sesli sohbetindir (voice/).
