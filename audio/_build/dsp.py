"""Ses işleme araçları. Bütün diziler 44,1 kHz; efektler tek kanal, müzik (n, 2)."""
import subprocess
from pathlib import Path

import numpy as np
from scipy.ndimage import minimum_filter1d
from scipy.signal import butter, sosfilt, sosfiltfilt

SR = 44100


def seconds(n):
    return int(round(n * SR))


def read(path, start=0.0, end=None, channels=1):
    cmd = ["ffmpeg", "-v", "error", "-i", str(path), "-ac", str(channels), "-ar", str(SR), "-f", "f32le", "-"]
    raw = subprocess.run(cmd, capture_output=True, check=True).stdout
    x = np.frombuffer(raw, np.float32).astype(np.float64)
    if channels > 1:
        x = x.reshape(-1, channels)
    return x[seconds(start) : None if end is None else seconds(end)].copy()


def write_ogg(path, x, quality):
    x = np.asarray(x, np.float32)
    channels = 1 if x.ndim == 1 else x.shape[1]
    path = Path(path)
    path.parent.mkdir(parents=True, exist_ok=True)
    cmd = ["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", str(channels), "-i", "-",
           "-c:a", "libvorbis", "-q:a", str(quality), "-map_metadata", "-1", "-fflags", "+bitexact", "-flags:a", "+bitexact", str(path)]
    subprocess.run(cmd, input=x.tobytes(), check=True)


# --- Biçim ---

def fade(x, fade_in=0.002, fade_out=0.02):
    x = x.copy()
    a, b = min(seconds(fade_in), len(x)), min(seconds(fade_out), len(x))
    shape = (-1,) + (1,) * (x.ndim - 1)
    if a:
        x[:a] *= np.linspace(0, 1, a).reshape(shape)
    if b:
        x[-b:] *= (np.linspace(1, 0, b) ** 2).reshape(shape)
    return x


def trim(x, db=-45.0, pad=0.004):
    """Baştaki ve sondaki sessizliği atar; eşik en yüksek noktaya göredir."""
    loud = np.flatnonzero(np.abs(x) > np.abs(x).max() * 10 ** (db / 20))
    p = seconds(pad)
    return x[max(loud[0] - p, 0) : loud[-1] + p]


def mix(*parts):
    """(ses, başlangıç saniyesi, dB) üçlülerini toplar."""
    n = max(seconds(at) + len(x) for x, at, _ in parts)
    out = np.zeros((n,) + parts[0][0].shape[1:])
    for x, at, db in parts:
        i = seconds(at)
        out[i : i + len(x)] += x * 10 ** (db / 20)
    return out


def silence(duration):
    return np.zeros(seconds(duration))


def loop(x, overlap):
    """Sonunu başına yedirir; dosya dikişsiz döner."""
    n = seconds(overlap)
    t = np.linspace(0, np.pi / 2, n)
    out = x[: len(x) - n].copy()
    out[:n] = out[:n] * np.sin(t) + x[-n:] * np.cos(t)
    return out


def wrap(x, length):
    """Kuyruğu döngünün başına ekler (vuruşlu sesler ve müzik için)."""
    n = seconds(length)
    out = np.zeros((n,) + x.shape[1:])
    for i in range(0, len(x), n):
        part = x[i : i + n]
        out[: len(part)] += part
    return out


# --- Perde ---

def pitch(x, ratio, over=None):
    """Bant gibi: hızlanan ses incelir. ratio tek sayı ya da eğri olabilir; eğri çıkan sesin tamamına,
    over verilirse ilk o kadar saniyesine yayılır, sonra son değerinde kalır."""
    if np.isscalar(ratio):
        at = np.arange(0, len(x) - 1, ratio)
    else:
        points = np.linspace(0, 1, len(ratio))
        length = len(x) / np.interp(np.linspace(0, 1, 1000), points, ratio).mean() if over is None else over * SR
        at = np.cumsum(np.interp(np.arange(len(x) / min(ratio)) / length, points, ratio))
        at = at[at < len(x) - 1]
    if np.max(ratio) > 1.05:
        x = lowpass(x, min(SR * 0.47 / np.max(ratio), SR * 0.47))
    return np.interp(at, np.arange(len(x)), x)


# --- Süzgeç ve düzey ---

def _filter(x, kind, hz, order, zero_phase):
    sos = butter(order, hz, kind, fs=SR, output="sos")
    if zero_phase and len(x) > 100:
        return sosfiltfilt(sos, x, axis=0)
    return sosfilt(sos, x, axis=0)


def lowpass(x, hz, order=4, zero_phase=False):
    return _filter(x, "low", hz, order, zero_phase)


def highpass(x, hz, order=2, zero_phase=False):
    return _filter(x, "high", hz, order, zero_phase)


def bandpass(x, low, high, order=2):
    return _filter(x, "band", [low, high], order, False)


def audible_bass(x, split=170, cut=-7, drive=3.0, overtones=-3):
    """Bası küçük hoparlörde de duyulur yapar: derin kısmı kısar, onun yerine üst seslerini ekler."""
    low = lowpass(x, split, 2, zero_phase=True)
    peak = np.abs(low).max()
    if peak < 1e-5:
        return x
    # Kaydırılmış tanh hem tek hem çift katları üretir; kulak temel sesi bunlardan tamamlar.
    bent = (np.tanh(low / peak * drive + 0.5) - np.tanh(0.5)) * peak
    upper = lowpass(highpass(bent, split, 2), 1400, 2)
    return x - low + low * 10 ** (cut / 20) + upper * 10 ** (overtones / 20)


def loudest(x, window=0.08):
    """En yüksek pencerenin etkin düzeyi (dBFS). 150 Hz altı kulağa az geldiği için az sayılır."""
    y = highpass(x if x.ndim == 1 else x.mean(axis=1), 150, 2)
    n = min(seconds(window), len(y))
    c = np.cumsum(np.concatenate([[0.0], y * y]))
    return 10 * np.log10(np.max(c[n:] - c[:-n]) / n + 1e-12)


def level(x, db, ceiling=-1.0, window=0.08):
    """Ses düzeyini ayarlar; tepeler tavana yumuşak yaslanır."""
    x = x * 10 ** ((db - loudest(x, window)) / 20)
    top = 10 ** (ceiling / 20)
    knee = top * 0.7
    over = np.abs(x) > knee
    x[over] = np.sign(x[over]) * (knee + (top - knee) * np.tanh((np.abs(x[over]) - knee) / (top - knee)))
    return x


def by_ear(x):
    """Kulağın duyduğu: bası ve en tizi az sayan A eğrisi."""
    n = 2 * len(x)
    f2 = np.fft.rfftfreq(n, 1 / SR) ** 2
    curve = 12194**2 * f2**2 / ((f2 + 20.6**2) * np.sqrt((f2 + 107.7**2) * (f2 + 737.9**2)) * (f2 + 12194**2)) * 1.26
    return np.fft.irfft(np.fft.rfft(x, n) * curve, n)[: len(x)]


def level_by_ear(x, db, window=0.08):
    """Birbiriyle kıyaslanan sesler için: aynı sayı, kulağa aynı gürlükte gelir. Tepeler tavanı aşmaz."""
    for _ in range(4):
        x = limit(x * 10 ** ((db - loudest(by_ear(x), window)) / 20))
    return x


def limit(x, ceiling=-1.0):
    """Tepeleri duyulmadan bastırır; sesin geri kalanı değişmez."""
    top = 10 ** (ceiling / 20)
    peak = np.abs(x) if x.ndim == 1 else np.abs(x).max(axis=1)
    gain = np.minimum(1.0, top / np.maximum(peak, 1e-9))
    n = seconds(0.006)
    gain = minimum_filter1d(gain, 2 * n + 1)
    gain = np.convolve(np.pad(gain, n, mode="edge"), np.hanning(2 * n + 1) / np.hanning(2 * n + 1).sum(), "valid")
    return x * (gain if x.ndim == 1 else gain[:, None])


# --- Üretilen sesler ---

def tone(hz, duration, partials=(1.0,)):
    """hz tek sayı ya da eğri olabilir."""
    n = seconds(duration)
    curve = np.full(n, float(hz)) if np.isscalar(hz) else np.interp(np.linspace(0, 1, n), np.linspace(0, 1, len(hz)), hz)
    phase = 2 * np.pi * np.cumsum(curve) / SR
    return sum(a * np.sin(phase * (i + 1)) for i, a in enumerate(partials))


def noise(duration, seed):
    return np.random.default_rng(seed).standard_normal(seconds(duration))


def shape(x, points):
    """(saniye, düzey) noktalarından geçen zarf uygular."""
    t, v = zip(*points)
    return x * np.interp(np.arange(len(x)) / SR, t, v)


def formants(x, track, frame=512):
    """Zamanla değişen ağız rezonansı. track: (saniye, F1, F2, açıklık) noktaları."""
    t, f1, f2, opening = (np.array(v, float) for v in zip(*track))
    window = np.hanning(frame * 2)
    hz = np.fft.rfftfreq(frame * 2, 1 / SR)
    pad = np.concatenate([np.zeros(frame), x, np.zeros(frame * 2)])
    out = np.zeros(len(pad))
    norm = np.zeros(len(pad))
    hop = frame // 2
    for i in range(0, len(pad) - frame * 2, hop):
        now = i / SR
        a, b, o = np.interp(now, t, f1), np.interp(now, t, f2), np.interp(now, t, opening)
        gain = 0.06 + 1 / (1 + ((hz - a) / 130) ** 2) + 1.6 * o / (1 + ((hz - b) / 180) ** 2) + 1.2 * o / (1 + ((hz - 2500) / 350) ** 2)
        gain /= 1 + (hz / (900 + 4500 * o)) ** 4
        spec = np.fft.rfft(pad[i : i + frame * 2] * window) * gain
        out[i : i + frame * 2] += np.fft.irfft(spec) * window
        norm[i : i + frame * 2] += window**2
    out /= np.maximum(norm, 1e-3)
    return out[frame : frame + len(x)]
