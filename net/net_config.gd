class_name NetConfig
extends RefCounted
## Ağ katmanının teknik sayıları. Oyun dengesi burada değil, Tuning'dedir.

## Paket biçimi değişince artır; farklı sürümler birbirine bağlanamaz.
const PROTOCOL_VERSION := 1
const DEFAULT_PORT := 24565
const MAX_NAME_LENGTH := 16

const JOIN_TIMEOUT := 10.0           # sn, istemci bu sürede giremezse vazgeçer
const GHOST_AFTER := 2.0             # sn, bu kadar susanın yerine kendisi geri gelebilir
# Yanıt vermeyen oyuncu bu aralıkta düşürülür. Kısaltma: bölüm yüklerken donan makine de susar.
const PEER_TIMEOUT_MIN_MS := 5000
const PEER_TIMEOUT_MAX_MS := 15000
const PEER_TIMEOUT_TRIES := 8        # 2'nin kuvveti; 8 = art arda dört cevapsız deneme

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

# Kanallar: biri tıkanınca öteki beklemesin. 0 oturum ve olaylar içindir.
const CHANNEL_MOVE := 1
const CHANNEL_ITEM := 2
# 3. kanal sesli sohbetindir (voice/).
