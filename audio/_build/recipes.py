"""Ses tariflerinin listesi. Tarifler sfx_house.py, sfx_obstacles.py, sfx_finale.py ve sfx_emotes.py içindedir."""

#: Dosya adı -> (yapan, çeşit, düzey dB, ogg kalitesi, düzey penceresi sn, dönüyor mu, kulağa göre mi)
RECIPES = {}


def cue(name, count=1, db=-18.0, quality=3, window=0.08, looped=False, ear=False):
    """Tarifi kaydeder. db: en yüksek anın düzeyi; döngüler ve hafif sesler daha düşüktür. ear: düzey kulağa göre ölçülür."""
    def register(make):
        for i in range(count):
            RECIPES[f"{name}_{i + 1}" if count > 1 else name] = (make, i, db, quality, window, looped, ear)
        return make
    return register
