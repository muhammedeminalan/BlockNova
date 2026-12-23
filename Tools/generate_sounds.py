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


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    for build in (nova, jole, kristal, nova_music, jole_music, kristal_music):
        build()
    print(f"{len(list(OUT.glob('*-*')))} dosya: {OUT}")
