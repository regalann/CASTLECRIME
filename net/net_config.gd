class_name NetConfig
extends RefCounted
## Ağ katmanının teknik sayıları. Oyun dengesi burada değil, Tuning'dedir.

const DEFAULT_PORT := 24565
const MAX_NAME_LENGTH := 16
const MAX_HELLO_BYTES := 1024        # odaya girerken tanıtılan ad ve kimlik bundan uzun olamaz
## Valve'ın herkese açık deneme numarası (Spacewar). Oyun Steam'e kaydedilince kendi numarası yazılır.
const STEAM_APP_ID := 480

const JOIN_TIMEOUT := 10.0           # sn, istemci bu sürede giremezse vazgeçer
# sn, girerken host'tan bu kadar haber gelmezse bağlantı baştan kurulur; kabul haberinden sonra iki katı beklenir.
# Kısaltma: odayı kuran bilgisayar yavaşsa her deneme bitmeden kesilir ve kimse giremez.
const JOIN_RETRY := 3.0
const GHOST_AFTER := 2.0             # sn, bu kadar susanın yerine kendisi geri gelebilir
const SILENCE_LIMIT := 10.0          # sn, hareket paketi bu kadar kesilen düşer
const FIRST_MOVE_LIMIT := 30.0       # sn, odaya yeni girene ilk hareketine kadar tanınan; oyunu ilk kez yükler
# ENet'in kendi sınırı, ms. Kopanı yukarıdaki ikisi düşürür, bu yalnızca onların arkasında durur. Kısaltma: ENet
# cevapsız her denemede beklemeyi ikiye katlar ve sınıra yeniden denemeden ÖNCE bakar. 10 saniyelik kesintiden
# sonraki deneme 20. saniyeyi bulabilir; sınır ondan kısaysa ağı çoktan dönmüş oyuncu düşer.
const PEER_TIMEOUT_MS := 30000
const NOTE_INTERVAL := 30.0          # sn, gecikme ve kayıp günlüğe bu arayla yazılır
const GOODBYE_MS := 3000             # odadan çıkardığımız cevap vermezse bağlantı yeri bu sürede boşalır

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
const LANDING_ROOM := 0.8            # m, ışınlanınca arkadaşının içine düşen en çok bu kadar itilir (iki devin yarıçapları toplamı)
const PUSH_FADE := 4.0               # m/sn², rüzgâr dinince payı bu hızla azalır

# Kanallar: biri tıkanınca öteki beklemesin. Sıra yalnızca aynı kanalda korunur, bu yüzden güvenilir giden her şey 0'dadır.
const CHANNEL_MOVE := 1
const CHANNEL_ITEM := 2
# 3. kanal sesli sohbetindir (voice/).
