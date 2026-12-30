class_name CreatureTuning
extends RefCounted
## Canlıların davranış sayıları. Hepsi varsayım [V].
## Kedinin uyanma eşiği, korktuğu boy, süt süresi ve arama süresi core/tuning.gd içindedir.
## player/body_tuning.gd gibi burada duruyor; gameplay masası isterse core/ altına taşır.

# Ortak
const ACCEL := 12.0               # m/sn²
const TURN_RATE := 480.0           # derece/sn
const STEP_UP := 0.4               # m, zemin bu kadar yukarıdan aranır
const FALL_SPEED := 6.0            # m/sn, basamakta ve rampada yüksekliğin değişmesi
const SIGHT_MASK := 1 | 8          # görüşü kesen katmanlar: dünya ve kapalı kapı kanadı
const REPATH_TIME := 0.3           # sn
const REPATH_DISTANCE := 0.5       # m, hedef bu kadar kayınca yol yeniden sorulur
const RUN_MARGIN := 1.2             # yürüme hızının bu katından hızlısı koşuyordur
const UNREACHABLE_GAP := 1.6       # m, yol hedefe bundan uzakta bitiyorsa oraya gidilemez

const SMALL_NAV_RADIUS := 0.25     # m, kedi ve kaz gibi küçüklerin gezinme ağı
const SMALL_NAV_HEIGHT := 0.75     # m, alçak geçitlerden geçerler

# Ağ: istemcideki kopyanın yeri
const SEND_RATE := 20.0            # /sn
const SMOOTHING := 14.0            # büyükse kopya yerine daha çabuk gider
const SNAP_DISTANCE := 3.0         # m, bundan uzağa süzülmez, atlar

# Kedi: duyma
const CAT_STIR_AT := 0.8           # Tuning.CAT_WAKE_AT'e giderken burada kulak kabartır
const CAT_SETTLE_AT := 0.3         # bunun altına inince yeniden dalar
const CAT_WAKE_TIME := 0.7         # sn, gerinme

# Kedi: kovalama. Koşan 5,2; yürüyen 3,2. Koşan kurtulur ama gürültü eder.
const CAT_CHASE_SPEED := 4.7       # m/sn
const CAT_WALK_SPEED := 1.6        # m/sn, yatağına veya süte
const CAT_CHASE_RANGE := 30.0      # m, yolun uzunluğu
const CAT_CHASE_TIME := 22.0       # sn, sonra yorulur
const CAT_SWITCH_GAIN := 1.5       # m, başka hırsız bu kadar yakınsa hedef değişir
const CAT_POUNCE_RANGE := 0.9      # m
const CAT_POUNCE_HEIGHT := 1.5     # m, masanın üstündekine de atlar
const CAT_POUNCE_REST := 4.0       # sn, yakalayınca kasılarak oturur
const CAT_MEOW := 14.0             # yakalayınca miyavlamanın şiddeti

# Kedi: korku ve süt
const CAT_SCARE_RANGE := 4.0       # m, uzun oyuncu bu kadar yaklaşınca kaçar
const CAT_FLEE_SPEED := 6.5        # m/sn
const CAT_FLEE_DISTANCE := 12.0    # m, kaçtığı yer korkutandan en az bu kadar uzak olsun
const CAT_SCARED_TIME := 20.0      # sn, saklandığı yerde bekler
const CAT_SMELL_RANGE := 6.0       # m, sütün kokusunu aldığı yol uzunluğu

# Şato sahibi: hız. Düz koşuda herkese yavaş yavaş yetişir; köşe dönen, saklanan ve arkadaşı eşya atan kurtulur.
const OWNER_WALK_SPEED := 2.4      # m/sn
const OWNER_HURRY_SPEED := 3.2     # m/sn, duyduğu yere giderken ve kovalamanın başında
const OWNER_CHASE_EDGE := 0.5      # m/sn, ısınınca kovaladığının koşusundan bu kadar hızlıdır
const OWNER_CHASE_MAX := 6.0       # m/sn; 1,30 m'den kısalar bundan hızlı koşar
const OWNER_WARM_UP := 4.0         # sn, kovalarken bu sürede tam hızına çıkar
const OWNER_SURPRISE_TIME := 0.8   # sn, yeni gördüğünü koşmadan önce gösterir
const OWNER_TEMPER := 0.1          # her sersemleyişten sonra bu kat daha hızlı kalkar
const OWNER_TEMPER_MAX := 5        # en çok bu kadar kez
const OWNER_RETURN_SPEED := 2.2    # m/sn
const OWNER_STROLL_SPEED := 2.2    # m/sn, kendiliğinden kalkıp gezinirken
const OWNER_STROLL_STOPS := 3      # bir gezintide uğradığı yer
const OWNER_STROLL_NEAR := 6.0     # m, yolun uzunluğu; yatak odasında dönüp durmaz
const OWNER_STROLL_FAR := 60.0     # m
const OWNER_STROLL_CLIMB := 6.0    # kat; durak seçerken bir metre yükseklik düz yolun bu kadarı sayılır
const OWNER_WAKE_TIME := 4.0       # sn, yatağından kalkar; uyku sersemidir, kimseyi görmez
const OWNER_LOOK_TIME := 2.4       # sn, vardığı yerde sağa sola bakar
const OWNER_LOOK_SWING := 75.0     # derece
const OWNER_LOOKED_AROUND := 2.0   # m, bu yakınlıktaki devriye noktasına da bakmış sayılır
const OWNER_PEEK_TIME := 2.0       # sn, saklanma yerinin kapağını tutar, açar, bakar
const OWNER_HANDLE_TIME: Array[float] = [1.0, 0.7, 0.45]  # sn, kapağı açmadan önce tutar; yüzüne her çarpılışta acele eder
const OWNER_PEEK_CHANCE := 0.6     # odadaki boş bir dolaba bakma olasılığı
const OWNER_GRAB_TIME := 1.6       # sn, yakaladıktan sonra durur

# Şato sahibi: görme
const OWNER_EYE := 1.65            # m
const OWNER_HALF_FOV := 60.0       # derece
const OWNER_CHASE_HALF_FOV := 100.0
const OWNER_FEEL_RANGE := 1.4      # m, arkasındakini de fark eder
const OWNER_SIGHT: Array[float] = [9.0, 16.0]  # m, gövdesi 1,00 ve 2,70 olanı gördüğü uzaklık
const OWNER_SIGHT_MIN := 5.0       # m, kısa boylu çömelince
const OWNER_NOTICE_TIME: Array[float] = [0.15, 1.0]  # sn, burnunun dibinde ve görüşün ucunda
const OWNER_NOTICE_FADE := 0.6     # /sn
const OWNER_SUSPECT_AT := 0.35     # fark etme bu orana gelince durup bakar

# Şato sahibi: duyma
const OWNER_HEAR_MIN := 0.25       # bundan hafif duyulanı önemsemez; fısıltı hep altındadır
const OWNER_HEAR_SURE := 0.5       # saklananın hangi dolapta konuştuğunu anlar
const OWNER_HEAR_CHASE := 0.75     # kovaladığının adımlarını bundan yüksek duyarsa izini sürer; koşanda 4,5 m
const OWNER_CLUE_FADE := 0.3       # /sn, eski sesin önemi azalır

# Şato sahibi: kovalama ve yakalama
const OWNER_GRAB_RANGE := 1.15     # m
const OWNER_GRAB_HEIGHT := 2.0     # m
const OWNER_GRAB_STRETCH := 1.6    # m, daha fazla yaklaşamıyorsa eğilip buraya kadar uzanır; masanın altındaki cüceye de yetişir
const OWNER_BENT_EYE := 0.4        # m, eğilince
const OWNER_CORNER_RANGE := 3.5    # m, yanına gidemediği ama gördüğü hırsıza (yatağın arkası, sandıkların arası) uzanabildiği yer
const OWNER_CORNER_TIME := 1.2     # sn, uzanmadan önce; kaçacak yeri olan bu sürede çıkar
const OWNER_LOSE_TIME := 0.4       # sn, gözden kaybolanın yerini bu kadar daha bilir
const OWNER_SAW_HIDING := 0.8      # sn, saklanmadan bu kadar önce gördüyse yerini bilir
const OWNER_NEAR_SPOT := 2.5       # m, kaybettiği yere bu kadar yakın dolabı mutlaka açar
const OWNER_LAST_MINUTE := 10.0    # sn, kovalama bitince aramaya en az bu kadar devam eder
const OWNER_CURTAIN_RANGE := 3.5   # m, perdenin altından ayakları görür
const OWNER_CURTAIN_TIME := 1.5    # sn
const OWNER_AJAR_RANGE := 8.0      # m, aralık kapağın ardındakini görür
const OWNER_AJAR_TIME: Array[float] = [0.5, 1.6]  # sn, dibindeyken ve uzaktan
const OWNER_BREATH_RANGE := 2.6    # m, nefesini tutmayanı duyar
const OWNER_BREATH_TIME: Array[float] = [2.8, 1.2]  # sn, sakin nefes ve soluk soluğa
const OWNER_LOST_LIMIT := 60.0     # sn, yatağına bu sürede dönemezse yatağında belirir

# Şato sahibi: kafasına gelen eşya
const OWNER_ROUSE_TIME := 0.5      # sn, uyurken çarpınca önce homurdanır, sonra uyanır
const OWNER_DAZE_TIME := 10.0      # sn, uyanıkken yere oturur, kimseyi görmez ve duymaz
const OWNER_DAZE_REST := 6.0       # sn, kalktıktan sonra bu sürede yeni eşya onu durdurmaz
const OWNER_SLAM_DAZE := 2.4       # sn, kapağı yüzüne yiyince
const OWNER_SLAM_PUSH := 1.4       # m, o sırada geri sendeler; kaçana yer açılır
const OWNER_SLAM_GLIMPSE := 0.8    # sn, sersemlemeden önce kaçanı bu kadar görür
const OWNER_STRUCK_CLUE := 3.0     # eşyanın geldiği yer, bundan hafif seslerden önemlidir
const OWNER_GIRTH := 0.38          # m, eşyanın çarptığı gövdenin yarıçapı
const OWNER_TALL := 1.95           # m
const OWNER_SITS_TALL := 1.4       # m, sersemleyip yerde otururken
const OWNER_LIES_AT := Vector3(0.0, 0.68, 0.1)  # yatağın ortasından, yatan gövdenin ortası

# Kazlar. Boyun sınırı, sayıları ve bağırışları core/castle_tuning.gd içindedir.
const GOOSE_WALK_SPEED := 1.1      # m/sn, elebaşının devriyesi
const GOOSE_FOLLOW_SPEED := 1.7    # m/sn
const GOOSE_CHASE_SPEED := 4.8     # m/sn
const GOOSE_FLEE_SPEED := 3.4      # m/sn
const GOOSE_CORN_SPEED := 2.6      # m/sn
const GOOSE_PAUSE := 3.0           # sn, devriyenin köşelerinde otlarlar
const GOOSE_ALERT_TIME := 0.2      # sn, bu kadar koşana başlarını kaldırırlar
const GOOSE_NOTICE_TIME := 0.8     # sn, sonra kovalarlar
const GOOSE_CALM_TIME := 3.0       # sn, kimse koşmayınca yatışırlar
const GOOSE_PECK_RANGE := 1.3      # m
const GOOSE_FEAR_RANGE := 3.5      # m, kısa oyuncudan kaçtıkları uzaklık
const GOOSE_FEAR_TIME := 1.5       # sn
const GOOSE_FLEE_STEP := 2.5       # m
const GOOSE_HOME_PULL := 0.6       # kaçarken kümese yönelme payı; 0 ise yalnızca uzağa kaçar
const GOOSE_FLOCK_PULL := 0.3      # kaçarken sürüden kopmama payı
const GOOSE_NEAR_COOP := 4.0       # m, kümese bu kadar yakınken sürülen içeri girer
const GOOSE_COOP_TIME := 12.0      # sn, sürgü kapanmazsa kümesten bu kadar sonra çıkarlar
const GOOSE_SMELL_RANGE := 14.0    # m
const GOOSE_EAT_TIME := 30.0       # sn

# Gözlü tablo. Göz hizası ve bağırışı core/castle_tuning.gd içindedir.
const PORTRAIT_NOTICE_TIME := 0.8  # sn, şüphelendikten sonra bağırır
const PORTRAIT_SHOUT_TIME := 2.5   # sn, bu kadar bağırır; sonra yeniden bakar
const PORTRAIT_LOOK_TIME := 0.25   # sn, gözlerinin yönünü yenileme aralığı

# Hayalet. Yaklaşma hızı core/castle_tuning.gd içindedir; yürüyen (3,2) ondan uzaklaşır.
const GHOST_ROAM_SPEED := 1.5      # m/sn
const GHOST_CARRY_SPEED := 3.6     # m/sn, yürüyerek yetişilmez, koşarak yetişilir
const GHOST_FLEE_SPEED := 5.0      # m/sn, ışıktan
const GHOST_RANGE := 22.0          # m, eşya taşıyanı bu yol uzunluğundan sezer
const GHOST_TOUCH_RANGE := 0.9     # m
const GHOST_CARRY_DISTANCE := 18.0 # m, kaptığını aşağı yukarı bu kadar uzağa bırakır
const GHOST_REST := 20.0           # sn, bıraktıktan sonra kimseye yaklaşmaz
const GHOST_THINK_TIME := 0.5      # sn
const GHOST_SEEN_RANGE := 14.0     # m
const GHOST_SEEN_HALF_FOV := 40.0  # derece
const GHOST_THAW_TIME := 0.4       # sn, bakış kesilince bu kadar daha donuk kalır
const GHOST_DASH_TIME := 2.5       # sn, kapınca bu kadar süre donmaz; dönüp bakmak hemen geri vermez
const GHOST_SHAME_TIME := 1.5      # sn, kaptığıyla bu kadar bakılınca utanıp bırakır

# Papağan. Duyma eşiği, gecikmesi ve bağırışı core/castle_tuning.gd içindedir.
const PARROT_REPEAT_TIME := 2.0    # sn, en az bu kadar bağırır
const PARROT_SMELL_RANGE := 3.0    # m, kafesin yanına konan bisküviyi yer
const PARROT_EAT_TIME := 40.0      # sn
const PARROT_PERCH := 1.52         # m, tünek
const PARROT_CAGE_GAP := 0.55      # m, kafesin ortası duvardan bu kadar öndedir

# Penguenler. Sayıları, adım sesi ve boy farkı core/castle_tuning.gd içindedir.
const PENGUIN_SPEED := 2.6         # m/sn, yürüyen anneye yetişemez ama izini sürer
const PENGUIN_STRIDE := 0.7        # m
const PENGUIN_NOISE_TIME := 0.5    # sn, sürünün adımları toplanıp bu aralıkla duyurulur
const PENGUIN_RANGE := 9.0         # m, bu kadar yakındakiler arasından en uzunu seçerler
const PENGUIN_KEEP_RANGE := 14.0   # m, annelerini bu uzaklıkta kaybederler
const PENGUIN_FIRST_GAP := 1.6     # m, sıranın başı annenin bu kadar arkasında
const PENGUIN_GAP := 0.8           # m, sıradaki iki penguenin arası
const PENGUIN_CALM_SPEED := 1.0    # m/sn
const PENGUIN_PAUSE := 12.0        # sn, gezdikleri her noktada beklerler
const PENGUIN_WAIT := 4.0          # sn, annesiz kalınca durup bekler, sonra dönerler
const PENGUIN_SMELL_RANGE := 12.0  # m
const PENGUIN_EAT_TIME := 30.0     # sn
const PENGUIN_BLOCK_AFTER := 0.4   # sn, bu kadar durunca yolu gövdeleriyle kapatırlar

# Kurmalı askerler. Müziğin süreleri ve borunun sesi core/castle_tuning.gd içindedir.
const SOLDIER_COUNT := 4
const SOLDIER_SPEED := 1.4         # m/sn
const SOLDIER_MOVING := 0.2        # m, durduğu yerden bu kadar kayan kıpırdamıştır
const SOLDIER_RANGE := 16.0        # m
const SOLDIER_KEY_RANGE := 1.4     # m, anahtar arkadan bu kadar yakından çekilir
const SOLDIER_KEY_ANGLE := 110.0   # derece, önünden sayılan taraf

# Taklit sandık. Tutma süresi ve sesi core/castle_tuning.gd içindedir.
const MIMIC_BITE_RANGE := 0.95     # m, sandığa dokunma uzaklığı
const MIMIC_GIGGLE_RANGE := 5.0    # m
const MIMIC_GIGGLE_TIME := 1.6     # sn
const MIMIC_ITEM_RANGE := 1.5      # m, yanına düşen eşyayı ısırır
const MIMIC_OPEN_TIME := 25.0      # sn, ısırdıktan sonra ağzı açık ve zararsız durur

# Ejderha. Horlama ve ninni süreleri core/castle_tuning.gd içindedir.
const DRAGON_STIR_AT := 1.0        # duyduklarının toplamı; tek gözünü açar
const DRAGON_WAKE_AT := 3.0        # uyanır
const DRAGON_CALM_DECAY := 0.2     # /sn
const DRAGON_AWAKE_TIME := 12.0    # sn
const DRAGON_LULL_KEEP := 1.3      # sn, saniyede bir gelen iki ses arası ninniyi bozmaz
const DRAGON_DEEP_SLEEP := 20.0    # sn, ninniden sonra hiçbir şey duymaz

# Sahibin misafiri. Çığlığı core/castle_tuning.gd içindedir.
const GUEST_WALK_SPEED := 1.3      # m/sn
const GUEST_FLEE_SPEED := 4.2      # m/sn
const GUEST_PAUSE := 5.0           # sn, vardığı odada oyalanır
const GUEST_SIGHT := 8.0           # m
const GUEST_NOTICE_TIME := 0.8     # sn
const GUEST_SCREAM_TIME := 1.4     # sn, sonra kaçar
const GUEST_COWER_TIME := 12.0     # sn, kaçtığı yerde kimseye bakmadan bekler
const GUEST_GREET_TIME := 3.0      # sn, cüceye el sallar
const GUEST_GREET_REST := 20.0     # sn, aynı cüceye yeniden el sallamaz
const GUEST_FAINT_TIME := 10.0     # sn
const GUEST_CALM_TIME := 6.0       # sn, ayılınca bu süre kimseyi fark etmez

# Yavru kediler. Sayıları ve miyavlamaları core/castle_tuning.gd içindedir.
const KITTEN_WAKE_AT := 0.6        # annelerinden (Tuning.CAT_WAKE_AT) önce uyanırlar
const KITTEN_CALM_DECAY := 0.3     # /sn
const KITTEN_SPEED := 3.4          # m/sn; yürüyene yetişir, koşan kurtulur
const KITTEN_HOME_SPEED := 2.4     # m/sn
const KITTEN_RANGE := 8.0          # m, uyanınca bu yakındakinin peşine takılırlar
const KITTEN_KEEP_RANGE := 14.0    # m, onu bu uzaklıkta kaybederler
const KITTEN_LOST_TIME := 2.0      # sn, kaybedince durup beklerler, sonra dönerler
const KITTEN_STRAY := 4.0          # m, yataktan bu kadar uzaklaşınca dışarı çıkmış sayılırlar
const KITTEN_HOME_RANGE := 2.0     # m, annelerine bu kadar yaklaşınca yanına kıvrılırlar
const KITTEN_FULL_TIME := 25.0     # sn, dönünce bu süre uyanmazlar
const KITTEN_SMELL_RANGE := 8.0    # m
const KITTEN_DRINK_TIME := 30.0    # sn
const KITTEN_SCARE_RANGE := 3.0    # m, uzun oyuncudan kaçarlar
