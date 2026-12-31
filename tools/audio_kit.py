"""The instruments and the objects. Nothing here is a plain beep: struck things ring at the uneven
pitches real metal and wood have, plucked strings are a delay line, and everything sits in a room."""
import os, wave
import numpy as np
from numba import njit
from scipy.signal import fftconvolve, butter, sosfilt

SR = 44100
rng = np.random.default_rng(1957)
T = lambda d: np.arange(int(SR * d)) / SR
note = lambda m: 440.0 * 2 ** ((m - 69) / 12)

# --- Tools ------------------------------------------------------------------
def band(x, lo=None, hi=None, order=2):
    if lo and hi: return sosfilt(butter(order, [lo, hi], "bandpass", fs=SR, output="sos"), x)
    return sosfilt(butter(order, lo or hi, "highpass" if lo else "lowpass", fs=SR, output="sos"), x)
def noise(n): return rng.normal(0, 0.35, n)
def ramp(t, a): return 0.5 - 0.5 * np.cos(np.pi * np.clip(t / max(a, 1e-4), 0, 1))
def fade(x, a=0.004, r=0.02):
    t = np.arange(x.shape[-1]) / SR
    return x * ramp(t, a) * ramp(t[::-1], r)
def wander(n, rate, seed=None):
    """A slow random drift between about -1 and 1, like a hand or a bellows."""
    r = np.random.default_rng(seed if seed is not None else rng.integers(1 << 30))
    k = max(4, int(n / SR * rate) + 4)
    return np.interp(np.arange(n), np.linspace(0, n, k), r.normal(0, 0.5, k))
def put(buf, at, x, gain=1.0, pan=0.0):
    """Adds x to a stereo buffer. Anything past the end wraps to the start, so loops have no seam."""
    if x.ndim == 1:
        a = (pan + 1) * np.pi / 4
        x = np.stack([x * np.cos(a), x * np.sin(a)]) * 1.2
    n, m = buf.shape[1], x.shape[1]
    i = int(round(at * SR)) % n
    while m > 0:
        k = min(m, n - i)
        buf[:, i:i + k] += gain * x[:, x.shape[1] - m:x.shape[1] - m + k]
        m -= k
        i = 0
def lay(buf, at, x, gain=1.0):
    """The same for a one-off mono sound: anything past the end is dropped."""
    i = max(0, int(at * SR))
    k = min(len(x), len(buf) - i)
    if k > 0: buf[i:i + k] += gain * x[:k]
def hall(length, size, bright, seed):
    """A made-up room: a few early bounces, then a tail that loses its treble first."""
    r = np.random.default_rng(seed)
    n = int(SR * length)
    t = np.arange(n) / SR
    out = []
    for ch in range(2):
        tail = np.zeros(n)
        for lo, hi, rt in ((60, 350, 1.0), (350, 1400, 0.95), (1400, 4500, 0.62 * bright), (4500, 11000, 0.3 * bright)):
            tail += band(r.normal(0, 1, n), lo, hi) * np.exp(-6.9 * t / (length * 0.85 * rt))
        tail *= ramp(t, 0.018 * size) * 0.05
        for k in range(9):
            i = int(SR * size * (0.007 + 0.0105 * k * r.uniform(0.8, 1.2)))
            if i < n: tail[i] += r.choice([-1, 1]) * 0.5 * 0.78 ** k
        out.append(tail)
    out = np.array(out)
    return out / np.sqrt((out ** 2).sum(1)).max()
BANK = hall(1.9, 1.5, 0.8, 3)            # marble, high ceiling
OFFICE = hall(0.42, 0.45, 0.6, 5)        # carpet, desks, one window
def loop_room(buf, room, wet):
    """Reverb round a loop: the tail of the last bar rings into the first."""
    n = buf.shape[1]
    ir = np.fft.rfft(room, n)
    return buf + wet * np.fft.irfft(np.fft.rfft(buf, n) * ir, n)
def one_room(x, room, wet, tail=None):
    """Reverb for a one-off. Mono in, mono out unless a stereo sound is given."""
    x = np.atleast_2d(x)
    extra = int(SR * (tail if tail is not None else room.shape[1] / SR))
    dry = np.pad(x, ((0, 0), (0, extra)))
    if x.shape[0] == 1: return dry[0] + wet * fftconvolve(dry[0], room[0])[:dry.shape[1]]
    return dry + wet * np.stack([fftconvolve(dry[c], room[c])[:dry.shape[1]] for c in range(2)])

# --- Struck and rubbed things ------------------------------------------------
def modes(dur, parts, hit=0.0004):
    """Something struck: parts are (pitch, loudness, seconds to die away)."""
    t = T(dur)
    x = np.zeros_like(t)
    for f, a, d in parts:
        if f < SR * 0.45: x += a * np.exp(-t / d) * np.sin(2 * np.pi * f * t + rng.uniform(0, 0.6))
    return x * np.clip(t / hit, 0, 1) * np.clip((dur - t) / (dur * .2), 0, 1)
def coin_ring(f, dur=0.35, hard=1.0):
    """A small bronze disc. Its overtones aren't in tune with each other, which is why it sounds like a coin."""
    w = lambda: rng.uniform(0.992, 1.008)
    x = modes(dur, [(f * w(), 1, .085), (f * 1.013 * w(), .55, .07), (f * 2.32 * w(), .5 * hard, .045), (f * 2.36 * w(), .3 * hard, .04), (f * 4.1 * w(), .32 * hard, .02), (f * 6.3 * w(), .16 * hard, .01)])
    lay(x, 0, band(noise(int(SR * .004)), 3000) * np.linspace(1, 0, int(SR * .004)), .5 * hard)
    return x
def wood(f, dur=0.3, damp=1.0, knock=1.0):
    x = modes(dur, [(f, 1, .05 / damp), (f * 1.58, .6, .035 / damp), (f * 2.43, .4, .024 / damp), (f * 3.61, .25, .016 / damp), (f * 5.2, .12, .01 / damp)], .0008)
    n = int(SR * .012)
    lay(x, 0, band(noise(n), 400, 3500) * np.linspace(1, 0, n) ** 2, .8 * knock)
    return x
def iron(f, dur=0.9, ring=1.0):
    return modes(dur, [(f, 1, .16 * ring), (f * 1.47, .7, .13 * ring), (f * 2.09, .6, .2 * ring), (f * 2.56, .4, .1 * ring), (f * 3.91, .35, .14 * ring), (f * 5.43, .2, .07 * ring), (f * 8.2, .1, .04 * ring)])
def thud(f0, f1, dur=0.5, d=0.12):
    t = T(dur)
    return np.sin(2 * np.pi * np.cumsum(f1 + (f0 - f1) * np.exp(-t * 32)) / SR) * np.exp(-t / d) * np.clip(t / .0015, 0, 1)
def paper(dur, rough=1.0, lo=900, hi=9000):
    """Paper is hundreds of tiny creases, thick at first and then sparse."""
    n = int(SR * dur)
    x = band(noise(n), lo, hi) * .1
    count = int(260 * dur * rough)
    for at in rng.beta(1.3, 2.2, count) * (n - 400):
        m = int(rng.uniform(20, 260))
        x[int(at):int(at) + m] += rng.normal(0, 1, m)[:len(x[int(at):int(at) + m])] * np.exp(-np.arange(m) / (m * .3))[:len(x[int(at):int(at) + m])] * rng.exponential(.35)
    x = band(x, lo, hi)
    t = np.arange(n) / n
    return fade(x * (np.sin(np.pi * t ** .6) * .8 + .2), .003, .03)
def ratchet(times, f=1900, d=.006):
    x = np.zeros(int(SR * (max(times) + .12)))
    for at in times: lay(x, at, modes(.05, [(f * rng.uniform(.94, 1.06), 1, d), (f * 1.7, .6, d * .7), (f * 2.9, .4, d * .5), (f * .31, .5, d * 2)]), rng.uniform(.6, 1))
    return x

# --- Instruments ---------------------------------------------------------------
def harmonium(m, dur, vol=1.0):
    """Brass reeds and a foot bellows. Two reeds a hair apart, and the air is never quite steady."""
    t = T(dur + .16)
    f = note(m)
    x = np.zeros_like(t)
    air = 1 + .05 * wander(len(t), 2.2)
    for cents, g, mult in ((-2.6, 1, 1), (3.1, .8, 1), (1.0, .3, 2)):
        ff = f * mult * 2 ** ((cents + rng.uniform(-1, 1)) / 1200)
        ph = 2 * np.pi * np.cumsum(ff * (1 + .0006 * wander(len(t), 1.5))) / SR + rng.uniform(0, 6)
        for k in range(1, 26):
            if ff * k > 9000: break
            a = k ** -.85 * (1 + 1.3 * np.exp(-((ff * k - 950) / 480) ** 2)) / (1 + (ff * k / 3400) ** 3)
            x += g * a * np.sin(k * ph + .7 * k)
    env = ramp(t, .075 + rng.uniform(0, .02)) * ramp((dur + .16) - t, .15)
    return vol * .1 * (x * air + band(noise(len(t)), 700, 5000) * .06) * env
@njit
def _string(n, period, burst, loss, bright):
    size = int(period) + 2
    line = np.zeros(size)
    out = np.zeros(n)
    w = 0
    last = 0.0
    for i in range(n):
        r = w - period
        while r < 0: r += size
        a = int(r)
        fr = r - a
        v = line[a % size] * (1 - fr) + line[(a + 1) % size] * fr
        last = bright * v + (1 - bright) * last
        v2 = last * loss + (burst[i] if i < len(burst) else 0.0)
        line[w] = v2
        out[i] = v2
        w = (w + 1) % size
    return out
def pluck(m, dur, vol=1.0, bright=.55, sustain=.35, body=((290, 9), (470, 7), (760, 6)), at=.18, tone=2600):
    """A plucked string with a wooden box behind it."""
    f = note(m) * 2 ** (rng.uniform(-4, 4) / 1200)
    period = SR / f - (1 - bright) / bright
    n = int(SR * dur)
    k = int(period)
    burst = band(noise(k * 2), None, min(tone, 18000)) * np.concatenate([np.ones(k), np.linspace(1, 0, k)])
    gap = max(1, int(k * at))
    burst[gap:] -= .9 * burst[:-gap]
    x = _string(n, period, burst, 10 ** (-3 / (f * sustain * 4)), bright)
    box = sum(band(x, fb / 1.12, fb * 1.12) * g / 6 for fb, g in body)
    x = .55 * x + box
    n2 = int(SR * .008)
    x[:n2] += band(noise(n2), 200, 1800) * np.linspace(1, 0, n2) * .5
    return vol * fade(x, .0005, min(.08, dur * .3))
def bass(m, dur, vol=1.0):
    x = pluck(m, dur, 1.0, .32, .5, ((98, 8), (190, 7), (310, 3)), .28, 900)
    return vol * (x + .5 * band(x, None, 160))
def tuba(m, dur, vol=1.0):
    """Brass gets brighter as it gets louder, and the lip slides up into the note."""
    t = T(dur + .1)
    f = note(m)
    blow = ramp(t, .045) * (.72 + .28 * np.exp(-t / .12)) * ramp((dur + .1) - t, .11)
    ph = 2 * np.pi * np.cumsum(f * (1 - .035 * np.exp(-t / .022) + .0025 * np.sin(2 * np.pi * 4.6 * t) * ramp(t - .25, .3))) / SR
    x = sum(blow ** (1 + k * .32) * k ** -.7 / (1 + (f * k / 520) ** 2.4) * np.sin(k * ph + k * .3) for k in range(1, 16))
    return vol * .5 * (x + band(noise(len(t)), 150, 900) * .05 * blow)
def clarinet(m, dur, vol=1.0):
    t = T(dur + .09)
    f = note(m)
    blow = ramp(t, .04) * ramp((dur + .09) - t, .085) * (1 + .05 * wander(len(t), 3))
    ph = 2 * np.pi * np.cumsum(f * (1 - .012 * np.exp(-t / .02) + .003 * np.sin(2 * np.pi * 5.1 * t) * ramp(t - .2, .3))) / SR
    x = np.zeros_like(t)
    for k in range(1, 18):
        if f * k > 8000: break
        a = (1 if k % 2 else .13 + .02 * k) * k ** -.95 / (1 + (f * k / 2300) ** 2.6)
        x += a * blow ** (1 + k * .12) * np.sin(k * ph)
    return vol * .42 * (x + band(noise(len(t)), 1200, 6000) * .035 * blow)
def celesta(m, dur=1.6, vol=1.0):
    f = note(m)
    x = modes(dur, [(f, 1, .55), (f * 1.003, .35, .5), (f * 2.0, .1, .3), (f * 2.76, .2, .16), (f * 5.4, .1, .06), (f * 8.9, .05, .025)], .0012)
    n = int(SR * .01)
    lay(x, 0, band(noise(n), 500, 4000) * np.linspace(1, 0, n) ** 2, .16)
    return vol * .5 * fade(x, .0003, .2)
def piano(m, dur, vol=.6):
    """An upright with the felt pedal down. High overtones run sharp and every note dies in two stages."""
    f = note(m)
    t = T(dur + .5)
    x = np.zeros_like(t)
    B = .00035 * 2 ** ((m - 60) / 12)
    dull = 1.05 + .9 * (1 - vol)
    for k in range(1, 24):
        fk = f * k * np.sqrt(1 + B * k * k)
        if fk > 7500: break
        a = k ** -dull * abs(np.sin(np.pi * k * .125)) * 2.2 / (1 + (fk / 2700) ** 2)
        d = 1.9 * (261 / f) ** .5 / (1 + .22 * k)
        for c in (-.7, .5):
            x += a * (.62 * np.exp(-t / (d * .32)) + .38 * np.exp(-t / (d * 1.5))) * np.sin(2 * np.pi * fk * 2 ** (c / 1200) * t + k)
    n = int(SR * .03)
    lay(x, 0, band(noise(n), 90, 700) * np.exp(-np.arange(n) / (SR * .007)), .5)
    return vol * .4 * x * ramp(t, .0022) * ramp((dur + .5) - t, .35)
def strings(m, dur, vol=1.0, shake=0.0):
    """Six players who don't quite agree."""
    t = T(dur + .25)
    x = np.zeros_like(t)
    f = note(m)
    for p in range(6):
        ff = f * 2 ** (rng.normal(0, 5) / 1200)
        ph = 2 * np.pi * np.cumsum(ff * (1 + .0035 * np.sin(2 * np.pi * rng.uniform(4.8, 6) * t + rng.uniform(0, 6)) + .0012 * wander(len(t), 3))) / SR
        for k in range(1, 20):
            if ff * k > 8500: break
            x += k ** -1.0 / (1 + (ff * k / 2600) ** 2) * np.sin(k * ph + rng.uniform(0, 6))
    x = band(x, 180) + band(noise(len(t)), 2000, 7000) * .5
    if shake: x *= .62 + .38 * np.sin(2 * np.pi * shake * t + .5 * wander(len(t), 5))
    return vol * .055 * x * ramp(t, .14) * ramp((dur + .25) - t, .24)

def whistle(line, total, old=0.0, seed=8):
    """One person whistling a whole line. `line` is (start, length, midi note, how hard).
    Between notes that touch, the pitch slides. Age makes it breathier, shakier and later."""
    r = np.random.default_rng(seed)
    n = int(SR * total)
    pitch = np.zeros(n)
    amp = np.zeros(n)
    prev_end, prev_m = -9.0, None
    pts_t, pts_p = [0.0], [float(line[0][2])]
    for at, dur, m, v in line:
        at = at + r.normal(0, .009 + .012 * old) + .014 * old
        slide = .05 + .03 * old
        if at - prev_end < .06 and prev_m is not None: pts_t += [at - slide * .4]; pts_p += [prev_m]
        else: pts_t += [at - .02]; pts_p += [m - r.uniform(.5, 1.3)]
        pts_t += [at + slide * .6]; pts_p += [m + r.normal(0, .05 + .1 * old)]
        end = at + dur - .012
        i, j = max(0, int(at * SR)), min(n, int(end * SR))
        t = np.arange(j - i) / SR
        swell = ramp(t, .035 + .03 * old) * ramp(t[::-1], .045 + .03 * old) * (.82 + .18 * np.sin(np.pi * np.clip(t / dur, 0, 1)))
        amp[i:j] = np.maximum(amp[i:j], swell * v)
        depth = (.16 + .16 * old) * ramp(t - .16, .22)
        pitch[i:j] += depth * np.sin(2 * np.pi * (5.6 - 1.1 * old) * t + r.uniform(0, 6))
        prev_end, prev_m = end, m
        pts_t += [end]; pts_p += [m - .12 * old]
    order = np.argsort(pts_t)
    pitch += np.interp(np.arange(n) / SR, np.array(pts_t)[order], np.array(pts_p)[order])
    pitch += (.05 + .13 * old) * wander(n, 3.5, seed + 1)
    ph = 2 * np.pi * np.cumsum(note(pitch)) / SR
    amp *= 1 + (.07 + .2 * old) * wander(n, 7, seed + 2)
    # The breath: hiss squeezed through the same lips, so it sits round the note.
    slow = band(r.normal(0, 1, n), None, 130) * 9
    hiss = band(r.normal(0, .3, n), 1800, 7500)
    x = amp * (np.sin(ph) * (1 - .3 * old) + .03 * np.sin(2 * ph) + (.05 + .13 * old) * slow * np.sin(ph + 1.1)) + amp ** .7 * hiss * (.018 + .05 * old)
    return .5 * x

# --- Writing files ----------------------------------------------------------------
def save_effect(path, x, peak=.8):
    """16-bit mono with a little dither. Silence at the end is cut off. Short ones stay WAV, because dozens
    of them play a second; anything longer than a second is Vorbis, at a tenth of the size."""
    heard = np.nonzero(np.abs(x) > np.abs(x).max() * .0012)[0]
    x = x[:min(len(x), heard[-1] + 1200)]
    x = x / (np.abs(x).max() + 1e-9) * peak
    x = fade(x, .0004, min(.03, len(x) / SR * .2))
    pcm = np.clip(x * 32767 + rng.uniform(-.5, .5, len(x)), -32767, 32767).astype("<i2")
    for end in (".wav", ".ogg"):
        if os.path.exists(path + end): os.remove(path + end)
    if len(x) > SR: return vorbis(path + ".ogg", pcm.tobytes(), 1, 5)
    with wave.open(path + ".wav", "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes(pcm.tobytes())
def vorbis(path, pcm, channels, quality):
    import subprocess
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "s16le", "-ar", str(SR), "-ac", str(channels), "-i", "-",
        "-map_metadata", "-1", "-c:a", "libvorbis", "-q:a", str(quality), path], input=pcm, check=True)
def save_ogg(path, x, gain, quality=2):
    """Stereo Vorbis, through ffmpeg. The gain is given, so the parts of the score keep their balance.
    Every part stays at 44,100: Godot's resampler rounds, and parts at different rates would drift apart."""
    x = np.tanh(x * gain * 1.05) / 1.05
    vorbis(path, (x.T * 32767).astype("<i2").tobytes(), 2, quality)
