class_name BodyTuning
extends RefCounted
## Gövde ve eşya fiziğinin sayıları. Hepsi varsayım [V].
## `core/tuning.gd` gameplay masasının olduğu için burada duruyor; o masa isterse oraya taşır.

# Çarpışma katmanları (bit değeri)
const LAYER_WORLD := 1
const LAYER_PLAYER := 2
const LAYER_ITEM := 4
const LAYER_DOOR := 8             # oyuncuyu ve eşyayı durdurur, kediyi ve şato sahibini durdurmaz
const LAYER_CREATURE := 16        # şato sahibinin gövdesi; yalnızca fırlatılan eşyaya çarpar
const SOLID := LAYER_WORLD | LAYER_DOOR

# Boyla değişenler; dizinin anlamı HeightRules.curve'dedir
# Dev 2,70 m'den geniş değildir: görünen gövde yalnızca uzar, omuzlar büyümez.
const RADIUS := [0.13, 0.22, 0.30, 0.38, 0.38]  # m
const ACCEL := [34.0, 30.0, 20.0, 7.0, 3.0]        # m/sn²
const BRAKE := [40.0, 36.0, 26.0, 9.0, 4.0]        # m/sn²
# Cücenin bacağı kısadır ama basamaktan (STEP_UP) yükseğe zıplar. Dev daha alçağa inmez:
# LAND_NOISE_DROP altında kalırsa inişi duyulmazdı.
const JUMP_HEIGHT := [0.35, 0.45, 0.40, 0.20, 0.20]  # m
# Tepe yüksekliği değişmez, havada geçen süre kısalır: inerken yer daha güçlü çeker. Dev ağır kalkar, sert iner.
const RISE_GRAVITY := [1.10, 1.05, 1.00, 0.95, 0.85]  # yerçekiminin katı
const FALL_GRAVITY := [1.25, 1.30, 1.35, 1.40, 1.50]
const AIR_CONTROL := [0.65, 0.55, 0.45, 0.35, 0.25]   # havada yön verirken ivmenin kaçta kaçı kalır
const HOP_CUT := [0.65, 0.65, 0.65, 0.85, 0.85]  # tuşu erken bırakınca yükselme hızının kalanı
const LAND_DIP := [0.015, 0.025, 0.04, 0.08, 0.16]  # m, kendi zıplamasından inince gözün çökmesi

# Zıplama
const AIR_DRIFT := 0.25           # tuşa basmayan havada bu kadar yavaşlar; momentumu sürer
const COYOTE_TIME := 0.1          # sn, kenardan çıktıktan sonra bu kadar geç basılan zıplama da sayılır
const HOP_AFTER := 0.05           # sn, tuş daha erken bırakılsa da yükselme bundan önce kesilmez
const DIP_DOWN := 0.06            # sn, inişte gözün çökmesi
const DIP_UP := 0.16              # sn, yeniden doğrulması

# Gövde
const CROUCH_RATIO := 0.6         # çömelince boyun kaçta kaçı kalır
const BENT_RATIO := 0.9           # gövde boyun bu oranından kısaysa eğilmiş sayılır
const HEIGHT_SMOOTH := 1.0        # m/sn, görünen boyun gerçek boya yaklaşması
const AT_ONCE := 1000.0           # sn, perde kapalıyken boy bu kadar süre geçmiş gibi tamamlanır
const WIDEN_SPEED := 0.4          # m/sn, gövde yarıçapının büyümesi
const POSE_SPEED := 4.0           # m/sn, çömelme ve doğrulma
const EYE_BELOW_TOP := 0.12       # m
const STEP_UP := 0.30             # m, çıkılabilen en yüksek basamak
const STEP_IN := 0.06             # m, basamağa çıkarken en az ilerleme
const STEP_SMOOTH := 2.5          # m/sn, basamakta gözün gövdeye yetişmesi

# Adım aralığı (m). core/tuning.gd'deki denge hesabı normal boyda
# yürürken saniyede 2, koşarken 3 adım varsayar; bu sayılar onu verir.
const STRIDE_CROUCH := 1.0
const STRIDE_WALK := 1.6
const STRIDE_RUN := 1.733
const STRIDE_SWIM := 1.2
const LAND_NOISE_DROP := 0.15      # m, bundan yüksekten iniş ses çıkarır
const LAND_MULT_MAX := 2.5        # yüksekten düşenin inişi, kendi zıplamasınınkinden en çok bu kat sert
const REPLICA_GROUND_GAP := 0.1   # m, uzaktaki kopya yere bu kadar yakınsa yerde sayılır
const REPLICA_VELOCITY_RATE := 8.0  # /sn, kopyanın hızını yumuşatma
const REST_TIME := 0.2            # sn, bu kadar durunca yürüyüş baştan başlar
const TELEPORT_DISTANCE := 1.0    # m, tek karede bundan büyük yer değişimi adım sayılmaz
const SHOVE_TOP := 10.0           # m/sn, itilen kendi hızıyla birlikte en çok bu hızla savrulur; host'un payı da budur
const PASS_TIME := 1.0            # sn, savrulan ile savuran iç içeyse ayrılmaları için bu kadar beklenir
const PART_SPEED := 0.8           # m/sn, iç içe duran arkadaşlar birbirinden bu hızla ayrılır

# Su. Kimin yürüyüp kimin yüzeceği ObstacleRules.can_wade içindedir.
const SPEED_SWIM := 1.8           # m/sn
const STEP_SWIM := 0.8            # bir kulacın şiddeti; yürüyen adımın iki katı
const SWIM_GRIP := 0.4            # suda hızlanma ve durma, karadakinin kaçta kaçı
const SWIM_RISE_MAX := 1.5        # m/sn, suyun gövdeyi kaldırma hızı
const SWIM_BUOYANCY := 15.0       # m/sn², suya düşenin yavaşlaması
const SWIM_EXIT_MARGIN := 0.03    # m, yürümeye dönmek için fazladan boy; sınırda gidip gelmesin
const SWIM_FLOOR_PROBE := 6.0     # m, yüzenin altında zemin aranan mesafe
const WADE_MULT_MIN := 0.6        # boyuna kadar suda yürüyenin hızı
const WATER_RISE_SPEED := 0.3     # m/sn, gelgitte yüzeyin hızı

# Rüzgâr. İtiş ve boy sınırları core/castle_tuning.gd içindedir.
const WIND_SHELTER_ASIDE := 0.5   # m, uzun arkadaşın arkasından en çok bu kadar yana kayılır

# Taşıma ve eşya
const CARRY_SLOW_PER_KG := 0.02
const CARRY_MULT_MIN := 0.45
const PUSH_FORCE := 60.0          # N, yürürken eşyayı itme
const IMPACT_MIN_SPEED := 1.0     # m/sn, bundan hafif çarpma sessizdir
const IMPACT_LOUDNESS := 0.9      # 1 kg, 1 m/sn çarpmanın şiddeti
const IMPACT_LOUDNESS_MAX := 25.0
const IMPACT_COOLDOWN := 0.15     # sn

# Dart (dart_flight.gd). Çizgi tahtadan 2,4 m uzaktadır.
const DART_SPEED := [8.0, 11.0, 15.0, 20.0, 28.0]        # m/sn
const DART_SWAY := [0.005, 0.009, 0.018, 0.04, 0.09]     # radyan, elin bakıştan en çok sapması
const DART_MAX_TIME := 3.0        # sn, hiçbir şeye değmeyen ok bundan sonra yok sayılır
