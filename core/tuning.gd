class_name Tuning
extends RefCounted
## Bütün denge sayıları burada. Başka dosyaya sayı gömme; buradan oku.
## Sahibi: gameplay masası. Diğer ajanlar değişikliği oradan ister.

const MAX_PLAYERS := 5

# Boy (metre)
const HEIGHT_BASE := 1.85
const HEIGHT_MIN := 1.00
const HEIGHT_MAX := 2.70
const TRANSFER_RATE := 0.25      # m/sn, tuş basılıyken
const TRANSFER_RANGE := 2.0      # m
const REACH_ABOVE_HEAD := 0.35   # uzanma yüksekliği = boy + bu

# Boyun etkisi: [en kısa, normal, en uzun]
const SPEED_MULT := [1.25, 1.0, 0.65]
const STEP_NOISE_MULT := [0.5, 1.0, 1.8]
const VOICE_PITCH := [1.45, 1.0, 0.70]

# Hareket (m/sn)
const SPEED_CROUCH := 1.6
const SPEED_WALK := 3.2
const SPEED_RUN := 5.2

# Gürültü: tek adımın ve bir saniyelik konuşmanın şiddeti
const STEP_CROUCH := 0.1
const STEP_WALK := 0.4
const STEP_RUN := 1.2
const VOICE_WHISPER := 0.2
const VOICE_NORMAL := 1.5
const VOICE_SHOUT := 8.0
const HEAR_RADIUS_PER_LOUDNESS := 10.0  # m
const METER_MAX := 100.0         # dolunca şato sahibi uyanır
const METER_DECAY := 3.0         # /sn

# Kedi
const CAT_WAKE_AT := 2.0
const CAT_CALM_DECAY := 0.3      # /sn
const CAT_SCARE_HEIGHT := 2.20   # bu boy ve üstü kediyi kaçırır
const CAT_MILK_TIME := 45.0      # sn

# Şato sahibi
const OWNER_SEARCH_TIME := 90.0  # sn

# Gün
const HEIST_TIME := 600.0        # sn
const QUOTA_FIRST_DAY := 500
const QUOTA_GROWTH := 1.35
