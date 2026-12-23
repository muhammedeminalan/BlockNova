#!/usr/bin/env python3
"""Tema seslerini ve müziklerini üretir. Hepsi burada sentezlenir; dışarıdan örnek ses kullanılmaz.

    python3 Tools/generate_sounds.py        # numpy gerekir

Çıktı: BlockNova/Resources/Sounds/<tema>-<efekt>.wav ve <tema>-music.wav
Adlar SoundPlayer.swift ile aynı olmalıdır. Kırılma seslerindeki gecikmeler animasyondaki patlama anına göredir.
"""
import wave
from pathlib import Path

import numpy as np

OUT = Path(__file__).resolve().parent.parent / "BlockNova/Resources/Sounds"
SR = 44100
rng = np.random.default_rng(7)


# ---------- temel parçalar ----------
def times(seconds, sr=SR):
    return np.arange(int(seconds * sr)) / sr


def note(name):
    step = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}[name[0]]
    step += name.count("#") - name.count("b")
    return 440 * 2 ** ((step + 12 * (int(name[-1]) + 1) - 69) / 12)


def glide(start, end, seconds, curve=1.0, sr=SR):
    """Perdesi kayan sinüs."""
    t = times(seconds, sr)
    freq = start * (end / start) ** ((t / seconds) ** curve)
    return np.sin(2 * np.pi * np.cumsum(freq) / sr)


def decay(seconds, rate, attack=0.003, sr=SR):
    t = times(seconds, sr)
    fade = np.minimum(1, (seconds - t) / min(0.02, seconds / 4))
    return np.minimum(1, t / attack) * np.exp(-t * rate) * fade


def partials(freq, seconds, ratios, rate, attack=0.002, sr=SR):
    """Çan, cam, marimba: (oran, güç, sönme çarpanı) listesinden ses kurar."""
    t = times(seconds, sr)
    out = np.zeros(len(t))
    for ratio, gain, speed in ratios:
        if freq * ratio < sr * 0.45:
            out += gain * np.sin(2 * np.pi * freq * ratio * t + ratio) * np.exp(-t * rate * speed)
    return out * np.minimum(1, t / attack) * np.minimum(1, (seconds - t) / min(0.02, seconds / 4))


def band(signal, low, high, sr=SR):
    spectrum = np.fft.rfft(signal)
    freq = np.fft.rfftfreq(len(signal), 1 / sr)
    shape = 1 / (1 + (low / np.maximum(freq, 1)) ** 4) / (1 + (freq / high) ** 4)
    return np.fft.irfft(spectrum * shape, len(signal))


def noise(seconds, low, high, sr=SR):
    raw = band(rng.standard_normal(int(seconds * sr)), low, high, sr)
    return raw / np.max(np.abs(raw))


def mix(seconds, *layers, sr=SR):
    """layers: (başlangıç, güç, ses)."""
    out = np.zeros(int(seconds * sr))
    for start, gain, sound in layers:
        begin = int(start * sr)
        end = min(len(out), begin + len(sound))
        out[begin:end] += gain * sound[: end - begin]
    return out


def reverb(signal, seconds, wet, low=300, high=6000):
    t = times(seconds)
    tail = band(rng.standard_normal(len(t)) * np.exp(-t * 6 / seconds), low, high)
    size = len(signal) + len(tail)
    wash = np.fft.irfft(np.fft.rfft(signal, size) * np.fft.rfft(tail, size), size)
    wash *= np.max(np.abs(signal)) / max(1e-9, np.max(np.abs(wash)))
    return np.pad(signal, (0, len(tail))) * (1 - wet) + wash * wet


def save(name, signal, peak):
    signal = signal / np.max(np.abs(signal)) * peak
    fade = min(len(signal), int(0.012 * SR))
    signal[-fade:] *= np.linspace(1, 0, fade)
    write(OUT / f"{name}.wav", signal, SR)


def write(path, signal, sr):
    with wave.open(str(path), "wb") as file:
        file.setnchannels(1)
        file.setsampwidth(2)
        file.setframerate(sr)
        file.writeframes((np.clip(signal, -1, 1) * 32767).astype("<i2").tobytes())


# ---------- Nova: sentez, uzay ----------
SYNTH = [(1, 1, 1), (2, 0.45, 1.5), (3, 0.22, 2), (5, 0.08, 3)]


def zap(freq, seconds=0.5, rate=8):
    return partials(freq, seconds, SYNTH, rate) + 0.5 * partials(freq * 1.006, seconds, SYNTH, rate)


def nova():
    save("nova-tap", mix(0.12, (0, 1, glide(900, 1500, 0.08) * decay(0.08, 45))), 0.35)
    save("nova-pick", mix(0.18, (0, 1, glide(420, 900, 0.14) * decay(0.14, 18)), (0.02, 0.3, zap(1760, 0.15, 30))), 0.32)
    save("nova-place", reverb(mix(0.28, (0, 1, glide(260, 90, 0.16) * decay(0.16, 18)), (0, 0.28, zap(1318, 0.24, 22))), 0.35, 0.18), 0.5)
    save("nova-invalid", mix(0.26, (0, 1, glide(190, 120, 0.22) * decay(0.22, 12)), (0, 0.35, glide(202, 126, 0.22) * decay(0.22, 12))), 0.4)

    rise = noise(0.3, 500, 7000) * times(0.3) / 0.3
    boom = mix(0.7, (0, 1, glide(150, 38, 0.6, 0.6) * decay(0.6, 6)), (0, 0.55, noise(0.6, 120, 3500) * decay(0.6, 9)))
    sparks = mix(0.9, *[(i * 0.045, 0.5 - i * 0.03, zap(f, 0.35, 13)) for i, f in enumerate(
        note(n) for n in ["A5", "C6", "E6", "G6", "A6", "C7", "E7"])])
    save("nova-clear", reverb(mix(1.25, (0, 0.35, rise), (0.24, 1, boom), (0.3, 0.42, sparks)), 0.8, 0.2), 0.8)

    chord = [(0.3 + i * 0.075, 0.6, zap(note(n), 0.9, 4)) for i, n in enumerate(["A4", "C5", "E5", "A5", "C6", "E6"])]
    save("nova-combo", reverb(mix(1.7, *chord, (0.3, 0.5, glide(110, 55, 0.8) * decay(0.8, 4))), 1.1, 0.3), 0.65)
    fanfare = [(0.45 + s, 0.6, zap(note(n), 1.1, 3)) for s, n in
               [(0, "C5"), (0.13, "E5"), (0.26, "G5"), (0.42, "C6"), (0.42, "E6"), (0.42, "G5")]]
    save("nova-record", reverb(mix(2.1, *fanfare), 1.2, 0.3), 0.7)
    fall = [(i * 0.24, 0.7, zap(note(n), 1.0, 3.5)) for i, n in enumerate(["E5", "C5", "A4", "E4"])]
    save("nova-over", reverb(mix(2.2, *fall, (0.72, 0.7, glide(110, 41, 1.3) * decay(1.3, 2.5))), 1.2, 0.3), 0.7)


# ---------- Jöle: baloncuk ve marimba ----------
MARIMBA = [(1, 1, 1), (3.9, 0.32, 3), (9.2, 0.1, 6)]


def bubble(freq, seconds=0.09):
    return glide(freq, freq * 2.3, seconds, 1.6) * decay(seconds, 14, 0.004)


def marimba(name, seconds=0.6, rate=9):
    return partials(note(name), seconds, MARIMBA, rate)


def jole():
    save("jole-tap", mix(0.1, (0, 1, bubble(620, 0.06))), 0.4)
    save("jole-pick", mix(0.14, (0, 1, bubble(420, 0.1))), 0.36)
    save("jole-place", mix(0.24, (0, 1, glide(340, 170, 0.09) * decay(0.09, 16)), (0.07, 0.7, bubble(380, 0.09))), 0.52)
    wobble = np.sin(2 * np.pi * np.cumsum(210 + 60 * np.sin(2 * np.pi * 13 * times(0.32))) / SR)
    save("jole-invalid", wobble * decay(0.32, 9), 0.4)

    scale = [note(n) / 1.6 for n in ["C5", "D5", "E5", "G5", "A5", "C6", "D6", "E6", "G6", "A6"]]
    pops = [(0.3 + i * 0.042, 0.85, bubble(f, 0.1)) for i, f in enumerate(scale)]
    squish = noise(0.28, 300, 1600) * np.sin(np.pi * times(0.28) / 0.28) ** 2
    save("jole-clear", mix(0.95, (0.04, 0.22, squish), *pops, (0.3, 0.5, glide(200, 80, 0.2) * decay(0.2, 14))), 0.6)

    tune = [(0.3 + s, 0.8, marimba(n)) for s, n in
            [(0, "C5"), (0.09, "E5"), (0.18, "G5"), (0.27, "C6"), (0.4, "E6"), (0.4, "G5")]]
    drops = [(0.75 + rng.uniform(0, 0.6), 0.25, bubble(rng.uniform(500, 1100))) for _ in range(9)]
    save("jole-combo", reverb(mix(1.6, *tune, *drops), 0.4, 0.14), 0.65)
    happy = [(0.45 + s, 0.8, marimba(n, 0.8, 7)) for s, n in
             [(0, "G5"), (0.11, "G5"), (0.22, "G5"), (0.36, "C6"), (0.36, "E5"), (0.58, "B5"), (0.7, "C6"), (0.7, "E6")]]
    save("jole-record", reverb(mix(1.8, *happy), 0.5, 0.15), 0.7)
    sad = [(i * 0.2, 0.8, marimba(n, 0.7, 6)) for i, n in enumerate(["G5", "E5", "D5", "C5"])]
    save("jole-over", reverb(mix(1.7, *sad, (0.85, 0.5, glide(420, 130, 0.6) * decay(0.6, 4))), 0.5, 0.15), 0.65)


# ---------- Kristal: cam ve çan ----------
GLASS = [(1, 1, 1), (2.76, 0.55, 1.6), (5.4, 0.3, 2.4), (8.93, 0.14, 3.4)]
BELL = [(0.5, 0.35, 0.6), (1, 1, 1), (2.0, 0.5, 1.5), (3.01, 0.28, 2.1), (4.2, 0.16, 3)]


def glass(freq, seconds=0.4, rate=14):
    return partials(freq, seconds, GLASS, rate, 0.0008)


def bell(name, seconds=1.4, rate=3.2):
    return partials(note(name), seconds, BELL, rate)


def kristal():
    save("kristal-tap", glass(2400, 0.12, 45), 0.28)
    save("kristal-pick", mix(0.25, (0, 1, glass(1700, 0.2, 26)), (0.03, 0.5, glass(2550, 0.2, 28))), 0.28)
    knock = noise(0.05, 700, 5000) * decay(0.05, 80, 0.0008)
    save("kristal-place", reverb(mix(0.35, (0, 0.7, knock), (0, 0.8, glass(1050, 0.3, 20)), (0, 0.6, glide(240, 150, 0.08) * decay(0.08, 30))), 0.4, 0.16), 0.48)
    save("kristal-invalid", mix(0.2, (0, 1, glide(210, 160, 0.14) * decay(0.14, 26)), (0, 0.4, noise(0.1, 300, 1500) * decay(0.1, 40, 0.001))), 0.42)

    cracks = [(t, 0.6, noise(0.04, 1800, 9000) * decay(0.04, 110, 0.0006)) for t in (0.11, 0.16, 0.22, 0.27)]
    crash = noise(0.5, 2200, 13000) * decay(0.5, 11, 0.001)
    shards = [(0.36 + abs(rng.normal(0, 0.24)), rng.uniform(0.12, 0.4), glass(rng.uniform(1500, 5200), 0.3, rng.uniform(16, 34)))
              for _ in range(38)]
    save("kristal-clear", reverb(mix(1.5, *cracks, (0.36, 0.8, crash), (0.36, 0.5, glide(170, 70, 0.2) * decay(0.2, 14)), *shards), 0.7, 0.18, high=9000), 0.72)

    run = [(0.3 + i * 0.07, 0.6, bell(n, 1.3, 4)) for i, n in enumerate(["D5", "F5", "A5", "D6", "F6", "A6"])]
    coins = [(0.75 + rng.uniform(0, 0.8), 0.22, glass(rng.uniform(3000, 4600), 0.25, 20)) for _ in range(12)]
    save("kristal-combo", reverb(mix(2.0, *run, *coins), 1.2, 0.3), 0.62)
    royal = [(0.45 + s, 0.6, bell(n, 1.6, 2.6)) for s, n in
             [(0, "D5"), (0.16, "F#5"), (0.32, "A5"), (0.52, "D6"), (0.52, "F#5"), (0.52, "A5"), (0.52, "D4")]]
    save("kristal-record", reverb(mix(2.4, *royal), 1.4, 0.32), 0.68)
    toll = [(i * 0.38, 0.8, bell(n, 1.8, 2.2)) for i, n in enumerate(["A4", "F4", "D4"])]
    save("kristal-over", reverb(mix(2.7, *toll), 1.4, 0.3), 0.68)


# ---------- Aslan: davul, bakır nefesli, kükreme ----------
def swept(freqs, harmonics, sr=SR):
    """Perdesi zamanla değişen, çok harmonikli ses. harmonics: güç listesi."""
    phase = 2 * np.pi * np.cumsum(freqs) / sr
    top = np.max(freqs)
    return sum(gain * np.sin(phase * (n + 1)) for n, gain in enumerate(harmonics) if top * (n + 1) < sr * 0.45)


def brass(name, seconds, sr=SR):
    t = times(seconds, sr)
    out = np.zeros(len(t))
    for n in range(1, 11):
        # Üst harmonikler geç açılır; nefeslinin parlaması budur.
        out += np.sin(2 * np.pi * note(name) * n * t) / n**0.9 * (1 - np.exp(-t * 60 / n))
    body = np.minimum(1, t / 0.03) * (0.72 + 0.28 * np.exp(-t * 9)) * np.minimum(1, (seconds - t) / 0.09)
    return out * body / 3


def drum(freq, seconds, rate, sr=SR):
    skin = glide(freq * 1.7, freq, seconds, 0.3, sr) * decay(seconds, rate, 0.002, sr)
    return skin + 0.22 * noise(seconds, 200, 2600, sr) * decay(seconds, rate * 4, 0.001, sr)


def roar(seconds):
    t = times(seconds)
    shape = np.sin(np.pi * np.clip(t / seconds, 0, 1) ** 0.6) ** 1.3
    pitch = 78 + 46 * shape + 5 * np.sin(2 * np.pi * 23 * t)
    throat = band(swept(pitch, [1 / (n + 1) ** 0.6 for n in range(24)]), 180, 1100)
    rough = 0.65 + 0.35 * np.sin(2 * np.pi * 31 * t + 2 * np.sin(2 * np.pi * 5 * t))
    return (throat / np.max(np.abs(throat)) + 0.55 * noise(seconds, 250, 1900)) * shape * rough


def rip(seconds, low, high):
    t = times(seconds) / seconds
    return noise(seconds, low, high) * np.sin(np.pi * t**0.5) ** 2


def aslan():
    save("aslan-tap", drum(210, 0.1, 42), 0.4)
    save("aslan-pick", mix(0.16, (0, 1, rip(0.12, 1200, 6000)), (0.02, 0.5, drum(260, 0.12, 34))), 0.26)
    save("aslan-place", mix(0.3, (0, 0.8, drum(110, 0.28, 15)), (0, 0.7, drum(330, 0.18, 22)), (0, 0.35, rip(0.05, 900, 4000))), 0.6)
    save("aslan-invalid", mix(0.3, (0, 1, drum(120, 0.14, 26)), (0.12, 0.8, drum(92, 0.16, 24))), 0.48)

    claws = [(i * 0.07, 0.75, rip(0.17, 1500 + i * 500, 9000)) for i in range(3)]
    embers = [(0.36 + rng.uniform(0, 0.4), 0.25, noise(0.03, 2500, 9000) * decay(0.03, 120, 0.0006)) for _ in range(14)]
    save("aslan-clear", reverb(mix(1.0, *claws, (0.3, 0.8, drum(68, 0.6, 7)), (0.32, 0.5, rip(0.3, 400, 5000)), *embers), 0.6, 0.16), 0.74)

    stadium = noise(1.8, 350, 2200) * np.sin(np.pi * times(1.8) / 1.8) ** 1.4
    hits = [(0.3 + s, 0.8, drum(82, 0.4, 9)) for s in (0, 0.18, 0.36)]
    save("aslan-combo", reverb(mix(2.0, (0.26, 1, roar(1.1)), (0.2, 0.3, stadium), *hits), 0.9, 0.2), 0.75)
    call = [(0.4 + s, 0.5, brass(n, d)) for s, d, n in
            [(0, 0.16, "D4"), (0.18, 0.16, "A4"), (0.36, 0.3, "G4"), (0.7, 1.0, "D5"), (0.7, 1.0, "A4"), (0.7, 1.0, "F#4")]]
    save("aslan-record", reverb(mix(2.1, *call, (0.7, 0.8, drum(82, 0.6, 6)), (0.6, 0.18, stadium)), 1.1, 0.24), 0.7)
    fall = [(s, 0.5, brass(n, d)) for s, d, n in [(0, 0.4, "D4"), (0.45, 0.4, "Bb3"), (0.9, 1.1, "G3"), (0.9, 1.1, "D3")]]
    save("aslan-over", reverb(mix(2.2, *fall, (0.9, 0.8, drum(64, 0.9, 4))), 1.1, 0.26), 0.66)


# ---------- Kartal: rüzgâr, tahta, kaval ----------
def flute(name, seconds, sr=SR):
    t = times(seconds, sr)
    freq = note(name) * (1 + 0.006 * np.sin(2 * np.pi * 5.2 * t) * np.minimum(1, t / 0.35))
    shape = np.minimum(1, t / 0.07) * np.minimum(1, (seconds - t) / 0.12)
    breath = noise(seconds, note(name) * 0.8, note(name) * 3, sr) * 0.1
    return (swept(freq, [1, 0.28, 0.12, 0.04], sr) + breath) * shape


def gust(seconds, low=300, high=2600, peak=0.4):
    t = times(seconds) / seconds
    shape = np.where(t < peak, t / peak, (1 - t) / (1 - peak)) ** 1.6
    return noise(seconds, low, high) * shape


def wood(freq, seconds=0.12, rate=42):
    return partials(freq, seconds, [(1, 1, 1), (2.7, 0.4, 1.8), (5.1, 0.15, 3)], rate, 0.0008)


def screech(seconds):
    t = times(seconds) / seconds
    freq = 2500 - 1000 * t**1.4 + 45 * np.sin(2 * np.pi * 34 * t * seconds)
    cry = swept(freq, [1, 0.5, 0.3, 0.12]) + 0.35 * noise(seconds, 1800, 6000)
    return cry * np.minimum(1, t / 0.08) * (1 - t) ** 0.8


def kartal():
    save("kartal-tap", wood(980, 0.09, 60), 0.36)
    save("kartal-pick", mix(0.18, (0, 1, gust(0.16, 900, 6000)), (0.02, 0.35, wood(1300, 0.1, 50))), 0.24)
    save("kartal-place", mix(0.2, (0, 1, wood(520, 0.16, 34)), (0, 0.5, glide(190, 110, 0.1) * decay(0.1, 26))), 0.52)
    save("kartal-invalid", mix(0.26, (0, 1, wood(300, 0.12, 36)), (0.1, 0.9, wood(230, 0.14, 32))), 0.46)

    flaps = [(0.3 + i * 0.075, 0.5 - i * 0.05, noise(0.05, 400, 3200) * decay(0.05, 55, 0.006)) for i in range(7)]
    tones = [(0.28 + i * 0.09, 0.2, flute(n, 0.4)) for i, n in enumerate(["A5", "D6", "E6"])]
    save("kartal-clear", reverb(mix(1.1, (0, 1, gust(0.8)), *flaps, *tones, (0.28, 0.35, wood(420, 0.2, 22))), 0.8, 0.2), 0.6)

    save("kartal-combo", reverb(mix(1.9, (0, 0.6, gust(1.5, 250, 2000)), (0.3, 0.62, screech(0.85)), (0.28, 0.9, drum(74, 0.7, 6)), (1.0, 0.24, screech(0.5))), 1.5, 0.34), 0.6)
    rise = [(0.4 + s, 0.55, flute(n, d)) for s, d, n in [(0, 0.2, "A4"), (0.2, 0.2, "D5"), (0.4, 0.2, "E5"), (0.62, 1.1, "A5"), (0.62, 1.1, "D5")]]
    save("kartal-record", reverb(mix(2.1, *rise, (0.62, 0.9, drum(74, 0.7, 6)), (0.9, 0.25, screech(0.6))), 1.4, 0.32), 0.66)
    fall = [(s, 0.6, flute(n, d)) for s, d, n in [(0, 0.35, "E5"), (0.36, 0.35, "D5"), (0.72, 1.3, "A4")]]
    save("kartal-over", reverb(mix(2.3, *fall, (0.4, 0.35, gust(1.8, 200, 1200))), 1.4, 0.34), 0.6)


# ---------- Kanarya: kuş sesi ve telli çalgı ----------
def chirp(freq, seconds=0.09, bend=1.45):
    """Hızla yükselip düşen tek cik."""
    t = times(seconds) / seconds
    return swept(freq * bend ** np.sin(np.pi * t**0.8), [1, 0.14]) * np.sin(np.pi * t) ** 0.8


def trill(freq, count, gap=0.055):
    return mix(count * gap + 0.1, *[(i * gap, 1, chirp(freq * (1.08 if i % 2 else 1), 0.05, 1.25)) for i in range(count)])


def uke(name, seconds=0.7, rate=6, sr=SR):
    return partials(note(name), seconds, [(1, 1, 1), (2, 0.55, 1.4), (3, 0.3, 2), (4, 0.16, 2.8), (5, 0.08, 4)], rate, 0.002, sr)


def kanarya():
    save("kanarya-tap", chirp(2200, 0.06), 0.28)
    save("kanarya-pick", mix(0.18, (0, 1, chirp(2500, 0.06)), (0.075, 0.8, chirp(2950, 0.06))), 0.24)
    save("kanarya-place", mix(0.26, (0, 1, uke("C5", 0.25, 16)), (0, 0.6, glide(300, 170, 0.08) * decay(0.08, 26)), (0.05, 0.16, chirp(2400, 0.06))), 0.5)
    save("kanarya-invalid", mix(0.32, (0, 1, uke("E4", 0.14, 20)), (0.12, 1, uke("Eb4", 0.18, 18))), 0.44)

    flock = [(0.28 + i * 0.05 + rng.uniform(0, 0.02), rng.uniform(0.3, 0.6), chirp(rng.uniform(2100, 4000), rng.uniform(0.05, 0.1))) for i in range(12)]
    steps = [(0.26 + i * 0.05, 0.7, uke(n, 0.5, 8)) for i, n in enumerate(["G4", "C5", "E5", "G5", "C6"])]
    flutter = noise(0.5, 900, 5000) * (0.5 + 0.5 * np.sin(2 * np.pi * 24 * times(0.5))) * np.sin(np.pi * times(0.5) / 0.5)
    save("kanarya-clear", reverb(mix(1.1, *steps, *flock, (0.28, 0.2, flutter)), 0.4, 0.14), 0.58)

    tune = [(0.28 + s, 0.7, uke(n, 0.8, 5)) for s, n in [(0, "C5"), (0.09, "F5"), (0.18, "A5"), (0.3, "C6"), (0.3, "F5"), (0.3, "A4")]]
    songs = [(0.45, 0.4, trill(2700, 7)), (0.95, 0.35, trill(3200, 9)), (1.45, 0.3, chirp(3500, 0.12))]
    save("kanarya-combo", reverb(mix(1.8, *tune, *songs), 0.5, 0.16), 0.62)
    party = [(0.4 + s, 0.7, uke(n, 1.0, 4)) for s, n in
             [(0, "G4"), (0.12, "C5"), (0.24, "E5"), (0.42, "D5"), (0.54, "E5"), (0.7, "G5"), (0.7, "C5"), (0.7, "E5")]]
    save("kanarya-record", reverb(mix(2.0, *party, (0.8, 0.35, trill(2900, 11))), 0.6, 0.17), 0.66)
    sad = [(i * 0.22, 0.8, uke(n, 0.9, 4)) for i, n in enumerate(["E5", "D5", "C5", "A4"])]
    save("kanarya-over", reverb(mix(1.9, *sad, (0.95, 0.3, chirp(2400, 0.28, 0.72))), 0.6, 0.17), 0.6)


# ---------- Fırtına: su, gök gürültüsü, yaylı ----------
def bowed(name, seconds, sr=SR):
    t = times(seconds, sr)
    freq = note(name) * (1 + 0.008 * np.sin(2 * np.pi * 6.3 * t) * np.minimum(1, t / 0.2))
    string = band(swept(freq, [1 / (n + 1) ** 0.8 for n in range(14)], sr), 350, 3400, sr)
    return string / np.max(np.abs(string)) * np.minimum(1, t / 0.018) * np.minimum(1, (seconds - t) / min(0.05, seconds / 3))


def droplet(freq, seconds=0.12):
    return glide(freq, freq * 1.9, seconds, 2.2) * decay(seconds, 26, 0.002)


def thunder(seconds):
    t = times(seconds)
    crack = noise(seconds, 500, 7000) * np.exp(-t * 16)
    rolls = sum(np.exp(-((t - at) ** 2) / 0.02) * gain for at, gain in ((0.12, 1), (0.42, 0.7), (0.75, 0.55), (1.1, 0.3)))
    return 0.7 * crack + 1.3 * noise(seconds, 35, 240) * rolls


def surf(seconds, low=400, high=4200):
    t = times(seconds) / seconds
    return noise(seconds, low, high) * np.sin(np.pi * t**0.7) ** 2


def firtina():
    save("firtina-tap", droplet(700, 0.08), 0.4)
    save("firtina-pick", mix(0.18, (0, 1, droplet(900, 0.1)), (0.05, 0.6, droplet(1250, 0.1))), 0.32)
    save("firtina-place", mix(0.3, (0, 0.8, glide(230, 95, 0.14) * decay(0.14, 18)), (0.01, 0.35, surf(0.2, 700, 5000)), (0.08, 0.5, droplet(620, 0.12))), 0.52)
    save("firtina-invalid", mix(0.3, (0, 1, bowed("D3", 0.12)), (0.12, 1, bowed("C#3", 0.17))), 0.36)

    drops = [(0.3 + rng.uniform(0, 0.6), rng.uniform(0.25, 0.55), droplet(rng.uniform(450, 1700), rng.uniform(0.07, 0.14))) for _ in range(22)]
    save("firtina-clear", reverb(mix(1.2, (0, 1, surf(0.95)), (0.28, 0.6, glide(140, 55, 0.4) * decay(0.4, 8)), *drops), 0.6, 0.16), 0.66)

    run = [(0.55 + i * 0.075, 0.45, bowed(n, 0.12)) for i, n in enumerate(["D5", "E5", "F5", "A5", "G5", "A5", "D6"])]
    save("firtina-combo", reverb(mix(2.1, (0.28, 1, thunder(1.7)), *run, (1.075, 0.45, bowed("D6", 0.6))), 0.9, 0.2), 0.78)
    joy = [(0.4 + s, 0.5, bowed(n, d)) for s, d, n in
           [(0, 0.12, "A4"), (0.13, 0.12, "D5"), (0.26, 0.2, "F5"), (0.48, 0.12, "E5"), (0.61, 0.12, "G5"), (0.75, 0.95, "A5"), (0.75, 0.95, "D5")]]
    save("firtina-record", reverb(mix(2.0, *joy, (0.75, 0.6, drum(88, 0.5, 8)), (0.3, 0.2, surf(1.4))), 0.9, 0.2), 0.66)
    calm = [(s, 0.5, bowed(n, d)) for s, d, n in [(0, 0.34, "F4"), (0.36, 0.34, "E4"), (0.72, 1.2, "D4"), (0.72, 1.2, "A3")]]
    save("firtina-over", reverb(mix(2.3, *calm, (0.6, 0.35, surf(1.7, 200, 1800))), 1.0, 0.24), 0.62)


# ---------- müzik ----------
MUSIC_SR = 22050


class Loop:
    """Sonu başına bağlanan döngü: taşan kuyruklar başa eklenir, ek yeri duyulmaz."""

    def __init__(self, seconds):
        self.data = np.zeros(round(seconds * MUSIC_SR))

    def add(self, start, gain, sound):
        index = (int(start * MUSIC_SR) + np.arange(len(sound))) % len(self.data)
        np.add.at(self.data, index, gain * sound)

    def echo(self, delay, gain, repeats=3):
        dry = self.data.copy()
        for turn in range(1, repeats + 1):
            self.data += np.roll(dry, int(delay * MUSIC_SR) * turn) * gain**turn

    def save(self, name, peak):
        # Sıkıştırılmaz: kodlayıcılar sona sessizlik ekler, döngü başa dönerken takılır.
        write(OUT / f"{name}-music.wav", self.data / np.max(np.abs(self.data)) * peak, MUSIC_SR)


def pad(freq, seconds):
    t = times(seconds, MUSIC_SR)
    shape = np.sin(np.pi * t / seconds) ** 1.2
    out = np.zeros(len(t))
    for detune in (0.997, 1, 1.003):
        for harmonic in range(1, 6):
            out += np.sin(2 * np.pi * freq * detune * harmonic * t + harmonic * detune * 9) / harmonic**1.9
    return out * shape


def pluck(name, seconds, table, rate):
    return partials(note(name), seconds, table, rate, 0.004, MUSIC_SR)


def nova_music():
    bar = 4.0
    chords = [("A2", "A3 C4 E4 B4"), ("F2", "A3 C4 F4 G4"), ("C3", "G3 C4 E4 D5"), ("G2", "G3 B3 D4 A4")] * 2
    loop = Loop(bar * len(chords))
    for index, (bass, notes) in enumerate(chords):
        start = index * bar
        loop.add(start - 1, 0.5, pad(note(bass), bar + 2))
        for name in notes.split():
            loop.add(start - 1, 0.2, pad(note(name), bar + 2))
    stars = "E5 A5 B5 G5 C6 A5 E5 D5 G5 E5 D6 B5 A5 E6 C6 B5".split()
    for index, name in enumerate(stars):
        loop.add(index * 2 + (0.5 if index % 3 == 1 else 0), 0.24, pluck(name, 1.6, SYNTH, 3.2))
    loop.echo(0.75, 0.45)
    loop.save("nova", 0.6)


def jole_music():
    beat = 60 / 104
    chords = [("C3", "C4 E4 G4"), ("G2", "B3 D4 G4"), ("A2", "C4 E4 A4"), ("F2", "C4 F4 A4")] * 4
    loop = Loop(beat * 4 * len(chords))
    tunes = [
        "G5 - E5 G5 | D5 - B4 D5 | E5 - C5 E5 | F5 E5 D5 -", "G5 - C6 G5 | B5 - G5 D5 | C6 - A5 E5 | F5 - G5 -",
        "E5 E5 - G5 | D5 D5 - G5 | C5 C5 - E5 | A4 C5 F5 -", "C6 - G5 E5 | B5 - D5 G5 | A5 G5 E5 C5 | D5 - E5 -",
    ]
    shaker = band(rng.standard_normal(int(0.05 * MUSIC_SR)), 4000, 10000, MUSIC_SR) * decay(0.05, 60, 0.002, MUSIC_SR)
    for bar, (bass, notes) in enumerate(chords):
        start = bar * 4 * beat
        for hit in (0, 2):
            loop.add(start + hit * beat, 0.75, pluck(bass, 0.7, [(1, 1, 1), (2, 0.3, 2)], 5))
        for hit in (1, 1.5, 3):
            for name in notes.split():
                loop.add(start + hit * beat, 0.16, pluck(name, 0.35, MARIMBA, 13))
        for hit in range(8):
            loop.add(start + hit * beat / 2, 0.05 if hit % 2 else 0.025, shaker / np.max(np.abs(shaker)))
        for hit, name in enumerate(tunes[bar // 4].split(" | ")[bar % 4].split()):
            if name != "-":
                loop.add(start + hit * beat, 0.42, pluck(name, 0.7, MARIMBA, 7))
    loop.echo(beat * 0.75, 0.22, 2)
    loop.save("jole", 0.6)


def kristal_music():
    beat = 60 / 84
    chords = ["D3 A3 D4 F4", "A2 A3 C#4 E4", "Bb2 F3 Bb3 D4", "F2 A3 C4 F4", "G2 G3 Bb3 D4", "D3 A3 D4 F4", "A2 E3 A3 C#4", "D3 A3 D4 F4"] * 2
    tune = ("F5 - A5 | E5 - C#5 | D5 F5 Bb5 | A5 - - | G5 Bb5 D6 | F5 - A5 | E5 G5 C#6 | D6 - - | "
            "A5 - D6 | C#6 - E5 | D6 Bb5 F5 | C6 - A5 | Bb5 G5 D5 | A5 F5 D5 | C#5 E5 A5 | D5 - -").split(" | ")
    loop = Loop(beat * 3 * len(chords))
    for bar, notes in enumerate(chords):
        start = bar * 3 * beat
        for hit, name in enumerate(notes.split()):
            loop.add(start + hit * beat * 0.75, 0.42 if hit == 0 else 0.22, pluck(name, 2.0, [(1, 1, 1), (2, 0.4, 1.6), (3, 0.2, 2.4)], 2.4))
        for hit, name in enumerate(tune[bar].split()):
            if name != "-":
                loop.add(start + hit * beat, 0.3, pluck(name, 2.2, BELL, 2.6))
    loop.echo(beat, 0.28, 3)
    loop.save("kristal", 0.6)


def aslan_music():
    """Davulun taşıdığı, bakır nefeslilerin yanıtladığı gece maçı havası."""
    beat = 60 / 100
    chords = [("D2", "D3 A3 F4"), ("Bb1", "D3 Bb3 F4"), ("G1", "D3 G3 Bb3"), ("A1", "E3 A3 C#4")] * 3
    loop = Loop(beat * 4 * len(chords))
    low, high, rim = drum(68, 0.5, 8, MUSIC_SR), drum(240, 0.25, 16, MUSIC_SR), drum(420, 0.1, 40, MUSIC_SR)
    lines = [
        "- - - - | - - - - | - - - - | - - - -",
        "D4 - F4 G4 | F4 - D4 - | Bb3 - D4 F4 | E4 - - -",
        "A4 - G4 F4 | D4 - F4 - | G4 F4 D4 Bb3 | C#4 - E4 -",
    ]
    for bar, (bass, notes) in enumerate(chords):
        start = bar * 4 * beat
        for hit in (0, 1.5, 2):
            loop.add(start + hit * beat, 0.6, low)
        for hit in (1, 3, 3.5):
            loop.add(start + hit * beat, 0.4, high)
        for hit in range(8):
            loop.add(start + (hit * 0.5 + 0.25) * beat, 0.09, rim)
        loop.add(start, 0.32, pluck(bass.replace("1", "2"), 2.2, [(1, 1, 1), (2, 0.6, 1.3), (3, 0.3, 2)], 1.6))
        for name in notes.split():
            loop.add(start + 2.5 * beat, 0.16, brass(name, beat * 0.4, MUSIC_SR))
            loop.add(start, 0.07, pad(note(name), beat * 4))
        for hit, name in enumerate(lines[bar // 4].split(" | ")[bar % 4].split()):
            if name != "-":
                loop.add(start + hit * beat, 0.34, brass(name, beat * 0.85, MUSIC_SR))
    loop.echo(beat * 0.75, 0.24, 2)
    loop.save("aslan", 0.6)


def kartal_music():
    """Yüksekte, sakin: pes bir tınının üstünde kaval ve seyrek davul."""
    beat = 60 / 76
    roots = ["A2", "A2", "D3", "E3", "F2", "G2", "D3", "A2"]
    tune = ("A4 - - C5 | D5 - E5 - | - - A5 G5 | E5 - - - | C5 - D5 E5 | D5 - B4 - | A4 - F4 G4 | A4 - - -").split(" | ")
    loop = Loop(beat * 4 * len(roots))
    frame, tick = drum(74, 0.8, 5, MUSIC_SR), partials(880, 0.1, [(1, 1, 1), (2.7, 0.4, 1.8)], 50, 0.001, MUSIC_SR)
    for bar, root in enumerate(roots):
        start = bar * 4 * beat
        for ratio, gain in ((1, 0.32), (1.5, 0.15), (2, 0.13)):
            loop.add(start - 0.8, gain, pad(note(root) * ratio, beat * 4 + 1.6))
        loop.add(start, 0.5, frame)
        loop.add(start + 2.5 * beat, 0.26, frame)
        for hit in (1, 3):
            loop.add(start + hit * beat, 0.05, tick)
        cells = tune[bar].split()
        for hit, name in enumerate(cells):
            if name != "-":
                held = 1
                while hit + held < 4 and cells[hit + held] == "-":
                    held += 1
                loop.add(start + hit * beat, 0.3, flute(name, beat * held * 0.98, MUSIC_SR))
    loop.echo(beat * 0.75, 0.38, 3)
    loop.save("kartal", 0.58)


def kanarya_music():
    """Zıplayan telli çalgı, ıslık gibi bir ezgi ve arada öten kuşlar."""
    beat = 60 / 116
    chords = ["F3 A3 C4 F4", "C3 G3 C4 E4", "D3 A3 D4 F4", "Bb2 F3 Bb3 D4"] * 4
    tunes = [
        "A5 - C6 A5 | G5 - E5 - | F5 - A5 F5 | D5 F5 - -", "C6 - A5 F5 | G5 E5 C5 - | D5 F5 A5 - | Bb5 A5 G5 -",
        "- - - - | - - - - | - - - - | - - - -", "F5 A5 C6 - | E5 G5 C6 - | F5 A5 D6 C6 | Bb5 - G5 -",
    ]
    loop = Loop(beat * 4 * len(chords))
    clap = band(rng.standard_normal(int(0.08 * MUSIC_SR)), 900, 5000, MUSIC_SR) * decay(0.08, 45, 0.001, MUSIC_SR)
    clap /= np.max(np.abs(clap))
    for bar, notes in enumerate(chords):
        start, names = bar * 4 * beat, notes.split()
        for hit in (0, 2):
            loop.add(start + hit * beat, 0.5, uke(names[0], 0.6, 6, MUSIC_SR))
        for hit in (0.5, 1, 1.5, 2.5, 3, 3.5):
            for index, name in enumerate(names[1:]):
                loop.add(start + hit * beat + index * 0.011, 0.13 if hit % 1 else 0.19, uke(name, 0.35, 12, MUSIC_SR))
        for hit in (1, 3):
            loop.add(start + hit * beat, 0.09, clap)
        for hit, name in enumerate(tunes[bar // 4].split(" | ")[bar % 4].split()):
            if name != "-":
                loop.add(start + hit * beat, 0.26, flute(name, beat * 0.8, MUSIC_SR))
        if bar // 4 == 2:
            for index in range(4):
                bird = trill(2300 + 260 * ((bar + index) % 3), 5)[::2]
                loop.add(start + (index + 0.5 * (bar % 2)) * beat, 0.09, bird)
    loop.echo(beat * 0.75, 0.18, 2)
    loop.save("kanarya", 0.58)


def firtina_music():
    """Yedi vuruşlu (2+2+3) hızlı yaylı ezgi; altında davul ve deniz."""
    step = 60 / 380
    bars = 24
    phrases = [
        "D5 E5 F5 E5 D5 C5 A4 | D5 E5 F5 G5 A5 - - | G5 F5 E5 F5 E5 D5 C5 | D5 - D5 - D5 - -",
        "A5 G5 F5 G5 F5 E5 D5 | C5 D5 E5 F5 E5 - - | A5 G5 F5 E5 F5 G5 E5 | D5 - A4 - D5 - -",
        "F5 - F5 E5 D5 E5 F5 | G5 - G5 F5 E5 F5 G5 | A5 G5 F5 E5 D5 C5 E5 | D5 - C5 - D5 - -",
    ]
    loop = Loop(step * 7 * bars)
    low, high = drum(84, 0.35, 11, MUSIC_SR), drum(190, 0.14, 26, MUSIC_SR)
    roots = ["D3", "D3", "C3", "D3"]
    for bar in range(bars):
        start = bar * 7 * step
        loop.add(start, 0.62, low)
        for hit in (2, 4):
            loop.add(start + hit * step, 0.36, high)
        loop.add(start + 5.5 * step, 0.2, high)
        root = note(roots[bar % 4])
        for ratio, gain in ((1, 0.16), (1.5, 0.1)):
            loop.add(start - 0.1, gain, pad(root * ratio, 7 * step + 0.25))
        phrase = phrases[(bar // 4) % 3].split(" | ")[bar % 4].split()
        for hit, name in enumerate(phrase):
            if name == "-":
                continue
            held = 1
            while hit + held < 7 and phrase[hit + held] == "-":
                held += 1
            loop.add(start + hit * step, 0.19, bowed(name, step * held * 0.96, MUSIC_SR))
            if bar >= 12:
                loop.add(start + hit * step, 0.07, bowed(name[:-1] + str(int(name[-1]) - 1), step * held * 0.96, MUSIC_SR))
    swell = band(rng.standard_normal(len(loop.data)), 250, 2200, MUSIC_SR)
    turn = np.arange(len(swell)) / len(swell)
    loop.add(0, 0.05, swell / np.max(np.abs(swell)) * (0.4 + 0.6 * np.sin(np.pi * 4 * turn) ** 2))
    loop.echo(step * 3, 0.2, 2)
    loop.save("firtina", 0.56)


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    # Rastgelelik sıradan geldiği için yeni temalar sona eklenir; yoksa eskilerin sesi değişir.
    for build in (
        nova, jole, kristal, nova_music, jole_music, kristal_music,
        aslan, kartal, kanarya, firtina, aslan_music, kartal_music, kanarya_music, firtina_music,
    ):
        build()
    print(f"{len(list(OUT.glob('*-*')))} dosya: {OUT}")
