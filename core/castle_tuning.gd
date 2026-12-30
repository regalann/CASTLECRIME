class_name CastleTuning
extends RefCounted
## Şatoların ve engellerin denge sayıları. Hepsi varsayım [V]. Tuning gibi sahibi gameplay masası.
## Şiddetler Tuning'deki STEP_* ve VOICE_* ile aynı ölçektedir.

# Ganimet: şatodaki toplam değer / günün hedefi
const LOOT_RATIO_FIRST := 1.8
const LOOT_RATIO_LAST := 1.6
const SAFE_SHARE := 0.10         # sahibin kasasındaki külçe / şatodaki toplam; hedef kasasız da tutar
const LOOT_EASY_MAX := 0.36      # normal boyla alınabilenler / beş kişilik hedef; iki kişinin hedefi (0,6) boysuz tutmaz

# Soygun her yeni bölümde bu kadar kısalır: 10, 9,5, 9 dakika
const HEIST_TIME_CUT := 30.0     # sn

# Hedefin oyuncu sayısına göre payı: 1, 2, 3, 4, 5 kişi
const QUOTA_BY_PLAYERS := [0.55, 0.6, 0.75, 0.88, 1.0]

# Sahip geceleri kendiliğinden kalkıp birkaç odayı dolaşır (NightRules.strolls)
const STROLLS := [1, 2, 2]          # bölüme göre gecede kaç kez
const STROLL_FIRST := [100.0, 190.0]  # sn, ilk gezintinin soygunun başına uzaklığı
const STROLL_GAP := [150.0, 230.0]  # sn, iki gezintinin başlangıcı arası

# Ortak eşikler. Bir oyuncu arkadaşına 50 cm verince ikisi birden sağlanır: 1,35 ve 2,35.
const TALL := 2.20               # yüksek kol, kapak, avize: bu boy yetişir
const HIGH_REACH := 2.55         # m, o parçaların tutma yüksekliği (TALL + REACH_ABOVE_HEAD)
const DEEP_VOICE := 2.35         # bu boy ve üstünün sesi "kalın" sayılır
const THIN_VOICE := 1.35         # bu boy ve altının sesi "ince" sayılır
const VOICE_LOCK_LOUDNESS := 0.6 # fısıltı saymaz
const VOICE_LOCK_TIME := 2.0     # sn
const VOICE_LOCK_RANGE := 4.0    # m

# geese
const GOOSE_HERD_HEIGHT := 1.40  # bu boy ve altından kaçarlar, kümese sürülebilirler
const GOOSE_HONK := 1.85         # bir kazın bir saniyelik bağırışı
const GOOSE_COUNT := 5

# creaky_floor, gold_floor
const CREAK_HEIGHT := 1.60       # bundan uzunun altında gıcırdar
const CREAK_MULT := 4.0
const GOLD_MULT := 3.0

# clock_gong
const GONG_PERIOD := 75.0        # sn
const GONG_TIME := 10.0          # sn, bu sırada hiçbir gürültü sayılmaz

# cuckoo
const CUCKOO_NOISE := 15.0

# portrait: göz yüksekliği bu aralıktaysa görür
const PORTRAIT_EYE_MIN := 1.50
const PORTRAIT_EYE_MAX := 2.00
const PORTRAIT_NOISE := 12.0

# ghost
const GHOST_SPEED := 2.4         # m/sn, kimse bakmazken
const GHOST_LIGHT_TIME := 60.0   # sn, yakılan avizenin ömrü

# glass
const GLASS_BREAK_NOISE := 25.0  # eşya fırlatıp kırınca
const GLASS_BREAK_VALUE := 0.5   # o zaman içindekinin kalan değeri

# tide
const TIDE_PERIOD := 120.0       # sn
const TIDE_HIGH_TIME := 45.0     # sn
const TIDE_DEPTH := 1.80         # m
const TIDE_WADE_MARGIN := 0.25   # boy derinliği bu kadar aşarsa yürür, aşmazsa yüzer

# parrot
const PARROT_HEARS := 0.6        # bu şiddetten yüksek konuşmayı ezberler
const PARROT_DELAY := 6.0        # sn
const PARROT_NOISE := 12.0

# wind
const WIND_PERIOD := 20.0        # sn
const WIND_TIME := 6.0           # sn
const WIND_FULL_HEIGHT := 1.60   # bu boy ve altı tam savrulur, TALL ve üstü hiç
const WIND_PUSH := 4.0           # m/sn
const WIND_SHELTER := 1.5        # m, uzun arkadaşın arkasında bu mesafe korunaklıdır

# penguins
const PENGUIN_COUNT := 6
const PENGUIN_STEP := 0.3
const PENGUIN_HEIGHT_GAP := 0.10 # en uzun, ikinciden bu kadar uzun değilse kimi izleyeceklerini şaşırırlar

# soldiers
const MARCH_TIME := 6.0          # sn, müzik çalar
const FREEZE_TIME := 3.0         # sn, müzik susar; kıpırdayanı görürler
const FREEZE_GRACE := 0.3        # sn
const SOLDIER_NOISE := 25.0

# height_gate
const GATE_TOLERANCE := 0.05     # m

# fog
const FOG_TOP := 1.50            # m, başı bunun altında kalan öksürür
const COUGH_PERIOD := 3.0        # sn
const COUGH_NOISE := 6.0
const FOG_CLEAR_TIME := 30.0     # sn, havalandırma kolu çekilince

# mimic
const MIMIC_HOLD_TIME := 15.0    # sn, kimse kurtarmazsa kendisi bırakır
const MIMIC_PULL_TIME := 3.0     # sn, bir arkadaşın çekmesi
const MIMIC_PULL_TIME_TALL := 1.0
const MIMIC_NOISE := 20.0

# dragon
const DRAGON_BREATH_PERIOD := 10.0  # sn
const DRAGON_SNORE_TIME := 4.0      # sn, horlarken hiçbir gürültü sayılmaz
const LULLABY_TIME := 5.0           # sn, ince ve kalın ses birlikte
const LULLABY_RANGE := 8.0          # m

# Gecenin sürprizi (core/night_rules.gd)
const NIGHT_SURPRISE_CHANCE := 0.6  # gecelerin bu kadarında bir sürpriz olur
const NIGHT_TOLD_AT := 8.0          # sn, varış filmi bitince uyarısı çıkar
const BLACKOUT_TIME := 40.0         # sn, bir kesinti
const BLACKOUT_FIRST := [50.0, 130.0]  # sn, ilk kesintinin soygunun başına uzaklığı
const BLACKOUT_GAP := [90.0, 180.0] # sn, iki kesinti arası
const BLACKOUT_SIGHT := 0.55        # sahip ve misafir karanlıkta bu kat uzağı görür
const BLACKOUT_SIGHT_MIN := 4.0     # m, sahibin fenerinin aydınlattığı yer
const GUEST_SCREAM := 30.0          # bir çığlık sayacın üçte biri; sahibe 6 m yakında tek başına uyandırır
const KITTEN_COUNT := 3
const KITTEN_MEW_TIME := 3.0        # sn, iki miyav arası; her miyav sayacın bu sürede ineceği kadar gürültüdür
