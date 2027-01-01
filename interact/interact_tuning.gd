class_name InteractTuning
extends RefCounted
## Etkileşimin sayıları. Hepsi varsayım [V]. Oyunun ortak dengesi core/tuning.gd içindedir.

# Uzanma
const ARM := 1.35                # m, gövdenin ortasından eşyaya yatay mesafe; levels/docs/plan.md ile aynı
const HOST_SLACK := 0.5          # m, host uzaktaki oyuncuyu gecikmeli gördüğü için pay
const REACH_SLACK := 0.02        # m
const SWITCH_SLACK := 0.05       # m, çim döşemeden 3 cm alçaktır; CastleTuning.TALL orada da yetişmeli
const REACH_DOWN := 1.0          # m, ayağın bundan aşağısına uzanılmaz
const FLOOR_GAP := 0.12          # m, ayağın altında bu kadar yakında zemin yoksa havada sayılır
const GRAB_HEIGHT := 0.15        # m, eşyanın tabanından tutma noktasına; LevelLayout.STAND_GAP ile aynı

# Nişan: bakış çizgisi hedefe bu kadar yakın geçmeli (m)
const AIM_ITEM := 0.45
const AIM_SPOT := 0.7
const AIM_DOOR := 0.8
const AIM_SWITCH := 0.5
const AIM_FAR := 2.0             # m, göz hedefe bundan uzaksa (dev) nişan payı büyür
const AIM_FAR_GROWTH := 0.08     # m, her fazladan metre için

# Saklanma
const BREATH_HOLD := 12.0        # sn, dolu ciğerle nefesini bu kadar tutar; on şatoda sahip dolabın dibinde en çok 9 sn durdu
const BREATH_REFILL := 6.0       # sn, boş ciğer bu kadar sürede dolar
const BREATH_RECOVERED := 0.35   # nefesi yetmeyen, ciğeri bu kadar dolmadan yeniden tutamaz
const GASP_LOUDNESS := 1.5       # nefesi yetmeyince; sahip 10 m'den gelir, 5 m'den hangi dolap olduğunu bilir
const SLAM_TIME := 0.8           # sn, yüze çarpılan kapak bu kadar açık kalır
const SLAM_LATE := 250           # ms, uzaktaki oyuncu kapak açıldıktan sonra bu kadar gecikebilir

# Envanter
const POCKETS := 5
const HANDS := POCKETS           # büyük eşyanın yeri, ceplerden sonraki sıra

const VIEW_SIZE := 0.3           # m, kendi elindeki küçük eşya ekranda en çok bu kadar
const PALM_WIDTH := 0.34         # m, avucunda duran eşya başkasına en çok bu kadar geniş görünür
const VIEW_LONG := 0.52          # m, ince uzun olan (asa, kılıç) en çok bu kadar
const VIEW_AREA := 0.05          # m2, onun ekranda kapladığı en büyük yer

# Bırakma ve fırlatma
const PUT_DOWN_DEPTH := 3.0      # m, usulca bırakılan eşya ayağın bu kadar altındaki yüzeye de konur
const THROW_SPEED := 7.0         # m/sn, 1 kg ve altı
const THROW_SPEED_MIN := 2.5
const THROW_LIFT := 1.2          # m/sn, düz bakarken de biraz havalansın
const FORCED_SPEED := 1.2        # m/sn, elinden düşen eşyanın savrulması
const HAND_RATIO := 0.6          # elin yüksekliği / gövde yüksekliği

# Arkadaşa şaka
const STUN_SPEED := 2.0          # m/sn, atılan eşya bundan yavaş değerse sersemletmez; 1 kg ve altı
const STUN_SPEED_HEAVY := 1.0    # m/sn, STUN_HEAVY ve üstü; ağır eşya elden yavaş çıkar ama yavaşken de devirir
const STUN_TIME := 1.7           # sn, 1 kg ve altı
const STUN_TIME_HEAVY := 3.0     # sn, STUN_HEAVY ve üstü
const STUN_HEAVY := 12.0         # kg
const STUN_GUARD := 3.0          # sn, kendine gelen bu kadar süre yeniden sersemlemez; kimse kilitli kalmasın
const SHOVE_ARM := 1.5           # m, iki gövdenin ortası arası
const SHOVE_SPEED := 4.0         # m/sn, eşit boyda; itenin boyu kaç katıysa o kadar artar
const SHOVE_SPEED_MIN := 0.8
const SHOVE_SPEED_MAX := 9.0
const SHOVE_LIFT := 1.6          # m/sn, ayağı yerden kesilsin
const SHOVE_LIFT_MAX := 2.6      # m/sn, cücenin zıplaması kadar: savrulan, boy istemeden yeni bir yere çıkamaz
const SHOVE_COOLDOWN := 0.7      # sn
const SHOVE_LOUDNESS := 1.0      # eşit boyda; hızı kadar artar
const SHOVE_STUN_RATIO := 1.8    # iten bu kadar kat uzunsa itilen sersemler de
const SHOVE_STUN_TIME := 1.2     # sn
const LID_TIME := 1.8            # sn, dışarıdan tutulan kapağı zorlayıp açmak; tutan kaç kat uzunsa o kadar uzar
const LID_TIME_MIN := 0.6
const LID_TIME_MAX := 4.0        # kimse içeride kilitli kalmasın
const LID_LOUDNESS := 3.0        # ardına kadar çarpan kapak

# Kırılma
const BREAK_SPEED := 2.5         # m/sn, bundan sert çarpan kırılgan eşya değer kaybeder
const BREAK_KEEP := 0.5          # her sert çarpmada kalan değer
const BREAK_FLOOR := 0.2         # ilk değerin bu kadarından aşağı inmez
const BREAK_LOUDNESS := 6.0

# Yem
const BAIT_DISTANCE := 0.75      # m, kabın ayağın önünde konduğu yer

# Kapı ve zindan
const DOOR_ARM := 1.7            # m
const DOOR_ANGLE := PI * 0.5     # radyan; fazlası kanadı köşedeki yan duvarın içine sokar
const DOOR_SPEED := 5.0          # radyan/sn
const CREATURE_DOOR_RANGE := 1.3 # m, kedi veya sahip bu kadar yaklaşınca kapı açılır
const RESCUE_ARM := 1.6          # m, tutulan arkadaşa uzaklık
const CELL_GAP := 0.8             # m, hücrede denenen yerlerin arası
const CELL_CLEARANCE := 0.02      # m, hücrede iki gövde arasında kalan en az boşluk
const FREE_TIME := 1.5           # sn, zindan kapısı bu kadar basılı tutularak açılır

# Sahibin kasası
const STEAL_TIME := 2.0          # sn, sahibin belindeki anahtar bu kadar basılı tutularak çalınır
const STEAL_NOISE := 3.0         # yatağın dibinde sayacı 24 doldurur; uykusu hafiflemişse iki, üç katı
const STEAL_NOISE_AFOOT := 0.45  # gezerken adımlarına karışır: sahip omzunun üstünden bakar ama uyanmaz
const SAFE_NOISE := 8.0          # ağır kapağın gıcırtısı

# Araba
const END_DAY_TIME := 1.5        # sn, gün yanlışlıkla bitmesin diye basılı tutulur

# Üs
const STATION_ARM := 1.9         # m, masanın öbür ucundaki makete de uzanılır; boy istemez
const STATION_DROP := 2.0        # m, bir kat yukarıdan uzanılmaz
const AIM_STATION := 0.3
const AIM_SEAT := 0.5
const AIM_BOARD := 0.7
const BUY_TIME := 1.0            # sn, kasa ortak: geliştirme yanlışlıkla alınmasın
const STATION_LIFT := 0.04       # m, bakılan şey bu kadar kalkar
const SHELF_CENTER := Vector3(1.12, 0.66, 0.0)  # kamyonetin alet rafı, şoför kapısının eksenlerinde: iki tekerin arası
const SHELF_STEP := 0.32         # m, raftaki aletlerin arası

# Guguk kuşu
const CUCKOO_WARNING := 1.5      # sn, kapak titrer; uzun biri yetişip tutabilir
const CUCKOO_SONG := 3.0         # sn

# Kaybolan eşya
const FALL_LIMIT := -10.0        # m, buranın altına düşen eşya geri döner
const LOST_TIME := 10.0          # sn, kimsenin uzanamadığı yerde bu kadar duran eşya da
const LOST_RECHECK := 60.0       # sn, uzanılabilene bu kadar sonra yeniden bakılır: ekip küçülmüş olabilir
const STILL_SPEED := 0.05        # m/sn, bundan yavaşı duruyor sayılır
