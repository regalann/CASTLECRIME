"""Pencerelerin işçiliği: KayKit duvarına eklenen taş çerçeve, kilit taşı, pervazın altındaki dişler, çivi.

Duvarın kendisi, deliği ve çarpışması KayKit'ten gelir; burada yalnızca üstüne konanlar çizilir (`glb_tools.dress`). Aynı
taştan boyandıkları için duvarla tek seferde çizilirler. İki yüz birbirinin aynısıdır: duvarın iki yanı da oda olabilir.
Pencere açıklığına hiçbir şey girmez; oradan eşya fırlatılır.
"""
from math import pi

from clockworks import plate
from gilding import Piece, box, finish, joined, orb, placed

STONE, DARK = "kk_stone", "kk_stone_dark"
FACE = -0.236                 # m, çerçevenin arkası: duvarın düz yüzünün hemen içi
CENTRE = (0.0, 1.85)          # kemer taşlarının derzleri buraya bakar
# KayKit penceresinin pahının dış kenarı, sağ üzengiden kemerin tepesine.
ARCH = [(1.090, 2.110), (1.080, 2.230), (1.040, 2.420), (0.910, 2.650), (0.720, 2.800), (0.500, 2.860), (0.0, 2.860)]


def _walk(path, share):
    """Kırık çizginin `share` (0-1) kadarındaki nokta."""
    steps = [((b[0] - a[0]) ** 2 + (b[1] - a[1]) ** 2) ** 0.5 for a, b in zip(path, path[1:])]
    left = share * sum(steps)
    for a, b, step in zip(path, path[1:], steps):
        if left <= step + 1e-9:
            t = left / step
            return a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t
        left -= step
    return path[-1]


def _away(at, by):
    x, z = at[0] - CENTRE[0], at[1] - CENTRE[1]
    far = (x * x + z * z) ** 0.5
    return at[0] + x / far * by, at[1] + z / far * by


def _stone(p, outline, deep, way, light):
    middle = tuple(sum(q[k] for q in outline) / len(outline) for k in (0, 1))
    p.add(placed(plate(outline, deep, 0.020, (0, FACE, 0), centre=middle), (0, 0, 0), (0, 0, way)), DARK, tones=lambda v, t, w: 0.10 + 0.66 * t + light)


def _surround(p, way):
    """Kemer taşları, kilit taşı ve yanların bir uzun bir kısa taşları."""
    count, gap = 6, 0.007
    for side in (1, -1):
        for k in range(count):
            shares = [(k + 0.0) / count * 0.925 + gap, (k + 0.5) / count * 0.925, (k + 1.0) / count * 0.925 - gap]
            near = [_away(_walk(ARCH, s), 0.014) for s in shares]
            far = [_away(q, 0.205 if k % 2 else 0.180) for q in near]
            outline = [(side * x, z) for x, z in near + far[::-1]]
            _stone(p, outline[::-side], 0.100 if k % 2 else 0.088, way, (0.0, 0.08, -0.05)[k % 3])
        for k in range(5):
            low, wide = 1.062 + 0.210 * k, 0.290 if k % 2 == 0 else 0.185
            outline = [(1.104, low), (1.104 + wide, low), (1.104 + wide, low + 0.196), (1.104, low + 0.196)]
            _stone(p, [(side * x, z) for x, z in outline][::side], 0.088 if k % 2 else 0.100, way, (0.06, -0.04, 0.02)[k % 3])
    # Kilit taşı öbürlerinden kalındır, üstünde baklava vardır.
    p.add(placed(plate([(-0.098, 2.835), (0.098, 2.835), (0.158, 3.130), (-0.158, 3.130)], 0.160, 0.026, (0, FACE, 0), centre=(0, 2.990)), (0, 0, 0), (0, 0, way)), DARK, tones=lambda v, t, w: 0.18 + 0.66 * t)
    p.add(placed(plate([(0, 2.905), (0.060, 2.990), (0, 3.075), (-0.060, 2.990)], 0.020, 0.014, (0, FACE - 0.158, 0), centre=(0, 2.990)), (0, 0, 0), (0, 0, way)), STONE, tones=lambda v, t, w: 0.30 + 0.60 * t)


def _dentils(p, way):
    """Pervazın altındaki diş dizisi."""
    p.add(joined([placed(box((0.110, 0.100, 0.072), (x * 0.232, FACE - 0.040, 0.704), 0), (0, 0, 0), (0, 0, way)) for x in range(-4, 5)]), DARK, tones=lambda v, t, w: 0.16 + 0.66 * t)


def arched(name):
    p = Piece(name, smooth=30)
    for way in (0.0, pi):
        _surround(p, way)
        _dentils(p, way)
    return finish([p], reach=0.20)


def timber(name):
    """Kütük çerçevenin geçmelerine dövme çivi, üst kütüğe iki kertik."""
    p = Piece(name, smooth=50)
    for way in (0.0, pi):
        heads = [placed(orb((0.040, 0.020, 0.040), (x, -0.470, z), 7, 3), (0, 0, 0), (0, 0, way)) for x in (-0.80, 0.80) for z in (1.175, 2.715)]
        p.add(joined(heads), DARK, tones=lambda v, t, w: 0.30 + 0.60 * t)
    return finish([p], reach=0.10)


# KayKit duvarından çıkarılanlar: (x, y) kutusuna değen kabartma taşlar çerçevenin altında kalırdı, duvarın dibindeki
# kırıklar oda ahşap kaplanınca süpürgeliğin üstünde duruyordu. x'in işareti önemsizdir.
RUBBLE = (0.0, 2.0, 0.27, 0.60)
CLEAR = {"arched": [(0.0, 1.43, 2.70, 3.20), (1.05, 1.43, 1.00, 3.20), RUBBLE], "timber": [RUBBLE]}
DRESS = {"wall_archedwindow_open": "arched", "wall_archedwindow_gated": "arched", "wall_window_open": "timber", "wall_window_open_scaffold": "timber"}
CATALOG = {"structure": {name: (lambda name=name, kind=kind: {"arched": arched, "timber": timber}[kind](name)) for name, kind in DRESS.items()}}
