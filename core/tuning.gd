class_name Tuning
extends RefCounted
## Bütün denge sayıları burada. Başka dosyaya sayı gömme; buradan oku.
## Sahibi: gameplay masası. Diğer ajanlar değişikliği oradan ister.

const MAX_PLAYERS := 5

# Boy (metre)
const HEIGHT_BASE := 1.85
const HEIGHT_MIN := 0.50         # cüce; tek sınır budur, gövdenin var olup yürüyebildiği en küçük boy
const HEIGHT_SMALL := 1.00       # etki eğrilerinin ara noktası
const HEIGHT_TALL := 2.70        # etki eğrilerinin ara noktası
## Sınır değil, sonuç: beş kişilik ekipte dört arkadaşın verebildiği bütün boy (7,25 m).
const HEIGHT_MAX := HEIGHT_BASE + (MAX_PLAYERS - 1) * (HEIGHT_BASE - HEIGHT_MIN)
const TRANSFER_RATE := 0.25      # m/sn, tuş basılıyken; normal boydan uzun veren boyu oranında hızlı verir
const TRANSFER_RANGE := 2.0      # m
const TRANSFER_KEEP_RANGE := 2.6 # m, aktarım bu mesafede kopar; aradaki pay ağ gecikmesi için
const TRANSFER_AIM_RADIUS := 0.5 # m, bakış çizgisi arkadaşa bu kadar yakın geçmeli
const TRANSFER_KEEP_AIM_RADIUS := 1.2  # m, başlamış aktarımda daha hoşgörülü
const TRANSFER_SYNC_INTERVAL := 0.05   # sn, akarken yeni boyların bildirilme aralığı
const REACH_ABOVE_HEAD := 0.35   # uzanma yüksekliği = boy + bu

# En yüksek eşyanın istediği boy: 1, 2, 3, 4, 5 kişi. 4 ve 5 kişide biri eksikken de alınabilir.
const TOP_NEEDED_HEIGHT := [1.80, 2.65, 3.60, 4.45, 5.80]
const PLAN_TOP_HEIGHT := 2.65     # şato planlarında en yüksek eşyaya yazılan boy
const ONE_GIVER_HEIGHT := 2.00     # bu kadar isteyen eşya kalabalık ekipte de yükselmez, tek arkadaş yeter

# Boyun etkisi: [0,50 m, 1,00 m, 1,85 m, 2,70 m, 7,25 m]. Okuyan: HeightRules.curve
const SPEED_MULT := [1.30, 1.25, 1.0, 0.65, 0.40]
const STEP_NOISE_MULT := [0.35, 0.5, 1.0, 1.8, 3.0]
const VOICE_PITCH := [1.80, 1.45, 1.0, 0.70, 0.45]

# Bakışın hantallığı ve baş sallanması, aynı beş boyda
const TURN_LAG := [0.0, 0.0, 0.0, 0.16, 0.30]  # sn, gövdenin fareyi izleme gecikmesi
const TURN_RATE_MAX := [1440.0, 1440.0, 1440.0, 160.0, 90.0]  # derece/sn
const TURN_BACKLOG_MAX := 100.0               # derece, fare gövdeden en çok bu kadar önde
const HEAD_BOB := [0.006, 0.012, 0.025, 0.06, 0.12]  # m
const STRIDE_LENGTH := [0.6, 1.0, 1.5, 2.2, 4.0]  # m, iki sallanma arası
const PITCH_LIMIT := 85.0                     # derece
const DIZZY_NOD := 14.0                       # derece, kafasına eşya gelenin başı bu kadar öne düşer
const DIZZY_ROLL := 12.0                      # derece, sersemken ufkun yana yatması
const DIZZY_SWAY := 4.0                       # derece, sersemken bakışın gezinmesi
const CAMERA_FOV := 75.0                      # derece, dikey; oyuncu ayarlardan değiştirebilir
const CAMERA_SNAP_DISTANCE := 1.0             # m, tek karede bundan büyük yer değişimi ışınlanmadır
const GAMEPAD_LOOK_SPEED := 200.0             # derece/sn
const CURTAIN_FADE := 0.6                     # sn, şato kurulunca karanlığın açılması

# Hareket (m/sn)
const SPEED_CROUCH := 1.6
const SPEED_WALK := 3.2
const SPEED_RUN := 5.2
const JUMP_BUFFER := 0.12        # sn, yere değmeden bu kadar önce basılan zıplama sayılır
const JUMP_FROM_CROUCH := 0.3    # sn, çömelikken basılan zıplama doğrulmayı en çok bu kadar bekler

# Gürültü: tek adımın ve bir saniyelik konuşmanın şiddeti
const STEP_CROUCH := 0.1
const STEP_WALK := 0.4
const STEP_RUN := 1.2
const VOICE_WHISPER := 0.2
const VOICE_NORMAL := 1.0
const VOICE_SHOUT := 9.0
const HEAR_RADIUS_PER_LOUDNESS := 10.0  # m
const METER_MAX := 100.0         # dolunca şato sahibi uyanır
# Sessizlikte sayacın saniyede inişi: 1, 2, 3, 4, 5 kişi. Kişi başına yaklaşık 1'dir: herkes durup konuşursa sayaç yerinde
# sayar, yürürken konuşurlarsa dolar. İki kişide de beş kişideki gibi inseydi sahip hiç uyanmazdı. Okuyan: NoiseRules.meter_decay
const METER_DECAY := [2.0, 2.0, 3.0, 4.0, 6.0]
# Dolu cep şıngırdar: ganimetin her biri yürüyenin ve koşanın adımına bu kadar kat ekler. Çömelen torbasını bastırır.
const JINGLE_PER_ITEM := 0.1
# Uyuyan sahibe yakın gürültü sayacı daha hızlı doldurur: METER_FAR / uzaklık kat. Okuyan: NoiseRules.closeness
const METER_FAR := 20.0          # m, bu kadar uzakta ve ötesinde gürültü olduğu gibi sayılır
const METER_CLOSE_MAX := 8.0     # başucunda (2,5 m ve yakını) en çok bu kat
# O gece uyandırıldıkça uykusu hafifler: ilk uykusunda 1 kat, bir kez uyandıktan sonra 2 kat... Okuyan: NoiseRules.light_sleep
const METER_LIGHT_SLEEP := [1.0, 2.0, 3.0]

# Kedi
const CAT_WAKE_AT := 2.0
const CAT_CALM_DECAY := 0.3      # /sn
const CAT_SCARE_HEIGHT := 2.20   # bu boy ve üstü kediyi kaçırır
const CAT_MILK_TIME := 45.0      # sn

# Şato sahibi
const OWNER_SEARCH_TIME := 90.0  # sn
const OWNER_SLEEPLESS_AT := 3    # aynı gece bu kaçıncı kez uyandırılırsa sabaha kadar arar, bir daha yatmaz

# Saklanma yerine sığan en uzun oyuncu (m)
const HIDE_MAX: Dictionary[StringName, float] = {
	&"chest": 1.30, &"bed": 1.60, &"wardrobe": 2.00, &"curtain": INF,
}

# Gün
const HEIST_TIME := 600.0        # sn, ilk bölümde; sonrakiler DayRules.heist_time ile kısalır
const QUOTA_FIRST_DAY := 1000
const QUOTA_GROWTH := 1.35
