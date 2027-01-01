class_name NetConfig
extends RefCounted
## Ağ katmanının teknik sayıları. Oyun dengesi burada değil, Tuning'dedir.

const DEFAULT_PORT := 24565          # EnetTransport, yalnızca testler
const MAX_NAME_LENGTH := 16
const MAX_HELLO_BYTES := 1024        # odaya girerken tanıtılan ad ve kimlik bundan uzun olamaz
## Valve'ın herkese açık deneme numarası (Spacewar), oyun Steam'e kaydedilene kadar. Kendi numaramız SteamLink.app_id()'de.
const STEAM_TRIAL_APP_ID := 480

# sn, host'tan hiç cevap gelmezse istemci bu sürede vazgeçer. Kısaltma: odayı o an kuran bilgisayar donmuş olabilir.
# Beklemek istemeyen "Vazgeç"e basar.
const JOIN_TIMEOUT := 30.0
# sn, yavaş bilgisayar bir şatoyu ilk kez çizerken bu kadar donabilir: ekran kartı olmayanda üs 54, ilk şato 47, ikinci
# günün şatosu 13 sn sürdü. Kapıda cevap vermiş host (son cevabından başlayarak), odaya yeni giren ve yeni şatoya yeni
# geçen bu kadar beklenir.
const FIRST_RUN_LIMIT := 60.0
# sn, donduğunu bildiren (EnetWatch) bu kadar beklenir. Çöken bildiremez, onu yukarıdakiler ve SILENCE_LIMIT düşürür;
# bu yalnızca hiç açılmayan oyunun sınırıdır. İlk çizim oyun güzelleştikçe uzuyor: 29 Aralık'ta 38, 31'inde 56 sn.
const FROZEN_LIMIT := 180.0
# sn, girerken host'tan bu kadar haber gelmezse bağlantı baştan kurulur. Host cevap verdikten sonraki her denemede ve
# kabul haberinden sonra iki katına çıkar: yoksa donan bilgisayarda her deneme yarıda kesilir ve kimse giremez.
const JOIN_RETRY := 3.0
# sn, Steam'in kendi sınırı 10'dur: host'un oyunu o sürede bağlantıyı açmazsa (şatoyu çizerken donmuşsa) Steam vazgeçer
# ama eklenti bunu söylemez, sonsuza dek bağlanıyor görünür.
const STEAM_JOIN_RETRY := 11.0
const GHOST_AFTER := 2.0             # sn, bu kadar susanın yerine kendisi geri gelebilir
const SIGN_LATE := 3.0               # sn, donan oyun saniyede bir haber verir; bu kadar gecikirse o da susmuş sayılır
const SILENCE_LIMIT := 10.0          # sn, hareket paketi bu kadar kesilen düşer
# ENet'in kendi sınırı, ms. Kopanı yukarıdakiler düşürür, bu yalnızca onların arkasında durur. En uzununun iki katından
# kısaltma: ENet cevapsız her denemede beklemeyi ikiye katlar ve sınıra yeniden denemeden ÖNCE bakar. 60 saniyelik
# kesintiden sonraki deneme 120. saniyeyi bulabilir; sınır ondan kısaysa ağı çoktan dönmüş oyuncu düşer.
const PEER_TIMEOUT_MS := 120000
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
