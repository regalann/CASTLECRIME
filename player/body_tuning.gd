class_name BodyTuning
extends RefCounted
## Gövde ve eşya fiziğinin sayıları. Hepsi varsayım [V].
## `core/tuning.gd` gameplay masasının olduğu için burada duruyor; o masa isterse oraya taşır.

# Çarpışma katmanları (bit değeri)
const LAYER_WORLD := 1
const LAYER_PLAYER := 2
const LAYER_ITEM := 4

# Boyla değişenler: [en kısa, normal, en uzun]
const RADIUS := [0.22, 0.30, 0.38]        # m
const ACCEL := [30.0, 20.0, 7.0]          # m/sn²
const BRAKE := [36.0, 26.0, 9.0]          # m/sn²
const JUMP_HEIGHT := [0.45, 0.40, 0.20]   # m

# Gövde
const CROUCH_RATIO := 0.6         # çömelince boyun kaçta kaçı kalır
const BENT_RATIO := 0.9           # gövde boyun bu oranından kısaysa eğilmiş sayılır
const HEIGHT_SMOOTH := 1.0        # m/sn, görünen boyun gerçek boya yaklaşması
const WIDEN_SPEED := 0.4          # m/sn, gövde yarıçapının büyümesi
const POSE_SPEED := 4.0           # m/sn, çömelme ve doğrulma
const EYE_BELOW_TOP := 0.12       # m
const AIR_CONTROL := 0.25         # havadayken ivmenin kaçta kaçı kalır
const STEP_UP := 0.30             # m, çıkılabilen en yüksek basamak
const STEP_IN := 0.06             # m, basamağa çıkarken en az ilerleme
const STEP_SMOOTH := 2.5          # m/sn, basamakta gözün gövdeye yetişmesi

# Adım aralığı (m). core/tuning.gd'deki denge hesabı normal boyda
# yürürken saniyede 2, koşarken 3 adım varsayar; bu sayılar onu verir.
const STRIDE_CROUCH := 1.0
const STRIDE_WALK := 1.6
const STRIDE_RUN := 1.733
const LAND_NOISE_DROP := 0.15      # m, bundan yüksekten iniş ses çıkarır
const REPLICA_GROUND_GAP := 0.1   # m, uzaktaki kopya yere bu kadar yakınsa yerde sayılır
const REPLICA_VELOCITY_RATE := 8.0  # /sn, kopyanın hızını yumuşatma
const REST_TIME := 0.2            # sn, bu kadar durunca yürüyüş baştan başlar
const TELEPORT_DISTANCE := 1.0    # m, tek karede bundan büyük yer değişimi adım sayılmaz

# Taşıma ve eşya
const CARRY_SLOW_PER_KG := 0.02
const CARRY_MULT_MIN := 0.45
const PUSH_FORCE := 60.0          # N, yürürken eşyayı itme
const IMPACT_MIN_SPEED := 1.0     # m/sn, bundan hafif çarpma sessizdir
const IMPACT_LOUDNESS := 0.9      # 1 kg, 1 m/sn çarpmanın şiddeti
const IMPACT_LOUDNESS_MAX := 25.0
const IMPACT_COOLDOWN := 0.15     # sn
