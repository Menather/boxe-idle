"""Génère toute la musique et tous les bruitages de assets/audio/, composés et synthétisés ici.

Aucun échantillon extérieur : tout part d'oscillateurs, de cordes calculées et de bruit.
Les musiques bouclent sans raccord : chaque queue de note déborde sur le début du morceau.
Dépendances : pip install numpy scipy, et ffmpeg pour l'Ogg Vorbis.
Usage : python3 tools/make_audio.py [nom...]   (sans nom, tout est refait)
"""
import subprocess
import sys
import wave
from functools import lru_cache
from pathlib import Path

import numpy as np
from scipy.signal import butter, fftconvolve, lfilter, sosfilt

SR = 44100
OUT = Path(__file__).resolve().parent.parent / "assets/audio"
# Niveaux visés : la musique en intensité perçue (LUFS), les bruitages en crête.
MUSIC_LUFS, JINGLE_LUFS, SFX_PEAK = -20.0, -17.0, 0.7

NAMES = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}


# --- Outils -------------------------------------------------------------------

def midi(name):
    """« C#4 » en numéro de note."""
    shift = name.count("#") - name[1:].count("b")
    return 12 * (int(name[-1]) + 1) + NAMES[name[0]] + shift


def hz(note):
    return 440.0 * 2 ** ((note - 69) / 12)


def noise(n, seed=0):
    return np.random.default_rng(seed).uniform(-1, 1, n)


def time(seconds):
    return np.arange(int(seconds * SR)) / SR


def band(x, low=None, high=None, order=2):
    if low and high:
        sos = butter(order, [low, high], "bandpass", fs=SR, output="sos")
    elif low:
        sos = butter(order, low, "highpass", fs=SR, output="sos")
    else:
        sos = butter(order, high, "lowpass", fs=SR, output="sos")
    return sosfilt(sos, x)


def fade(x, attack=0.002, release=0.02):
    """Bords adoucis : aucun son ne commence ni ne finit par un clic."""
    x = x.copy()
    a, r = max(1, int(attack * SR)), max(1, int(release * SR))
    x[:a] *= np.linspace(0, 1, a)
    x[-r:] *= np.linspace(1, 0, r)
    return x


def mix(*parts):
    """Superpose des sons de longueurs différentes : (signal, départ en secondes, gain)."""
    size = max(int(at * SR) + len(s) for s, at, _ in parts)
    out = np.zeros(size)
    for s, at, gain in parts:
        i = int(at * SR)
        out[i:i + len(s)] += s * gain
    return out


def loudness(x):
    """Intensité perçue d'un signal stéréo, d'après BS.1770 (pondération K, sans les silences)."""
    y = lfilter([1.53512485958697, -2.69169618940638, 1.19839281085285], [1, -1.69065929318241, 0.73248077421585], x, axis=0)
    y = lfilter([1, -2, 1], [1, -1.99004745483398, 0.99007225036621], y, axis=0)
    size = int(0.4 * SR)
    if len(y) < size:
        y = np.pad(y, ((0, size - len(y)), (0, 0)))
    power = np.array([np.mean(y[i:i + size] ** 2, axis=0).sum() for i in range(0, len(y) - size + 1, size // 4)])
    level = -0.691 + 10 * np.log10(power + 1e-12)
    kept = power[level > -70]
    gate = -0.691 + 10 * np.log10(kept.mean()) - 10
    return -0.691 + 10 * np.log10(power[level > gate].mean())


# --- Instruments --------------------------------------------------------------

def adsr(n, a, d, s, r):
    """n échantillons tenus, puis le relâchement."""
    t = np.arange(n + int(r * SR)) / SR
    env = np.where(t < a, t / max(a, 1e-4), s + (1 - s) * np.exp(-(t - a) / max(d, 1e-4)))
    tail = np.arange(len(t) - n)
    env[n:] = env[n - 1] * np.exp(-tail / (r * SR) * 5)
    return env


@lru_cache(maxsize=None)
def tone(note, dur, a=0.005, d=0.3, s=0.7, r=0.1, open_=3000.0, shut=900.0, sweep=0.2, odd=False, detune=0.0, vibrato=0.0, tilt=1.0):
    """Son additif dont le filtre se referme de `open_` à `shut` : cuivres, basses, nappes, solos."""
    n = int(dur * SR)
    env = adsr(n, a, d, s, r)
    t = np.arange(len(env)) / SR
    cutoff = shut + (open_ - shut) * np.exp(-t / sweep)
    out = np.zeros(len(env))
    for cents in ([0.0] if detune == 0 else [-detune, detune * 0.3, detune]):
        f = hz(note + cents / 100)
        wob = vibrato * np.minimum(1, np.maximum(0, t - 0.18) * 4) * np.sin(2 * np.pi * 5.6 * t)
        phase = 2 * np.pi * f * t + wob * f / 330 + cents
        for k in range(1, int(min(48, 13000 / f)) + 1, 2 if odd else 1):
            out += np.sin(k * phase) / k ** tilt / np.sqrt(1 + (k * f / cutoff) ** 4)
    return out * env * (0.5 if detune == 0 else 0.24)


@lru_cache(maxsize=None)
def string(note, dur, decay=0.996, bright=0.5):
    """Corde pincée calculée (Karplus-Strong)."""
    n = int(dur * SR)
    period = SR / hz(note) - 0.5
    whole, part = int(period), period % 1
    kick = np.zeros(n)
    kick[:whole] = band(noise(whole, int(note)), high=2000 + 9000 * bright, order=1)
    back = np.zeros(whole + 3)
    back[0] = 1
    for i, w in ((whole, 0.5 * (1 - part)), (whole + 1, 0.5), (whole + 2, 0.5 * part)):
        back[i] -= decay * w
    return fade(lfilter([1], back, kick), 0.001, 0.03)


@lru_cache(maxsize=None)
def power_chord(note, dur, muted=False):
    """Accord de guitare saturée : la corde, la quinte, l'octave, un ampli qui souffre."""
    raw = sum(string(note + i, dur, 0.93 if muted else 0.9985, 0.7) for i in (0, 7, 12))
    dirty = np.tanh(raw * 5) + 0.3 * np.tanh(raw * 14)
    return fade(band(band(dirty, high=4200, order=4), low=95) * 0.45, 0.002, 0.04)


@lru_cache(maxsize=None)
def bell(note, dur, ratio=3.5, depth=2.0):
    """Cloche et piano électrique en modulation de fréquence."""
    t = time(dur)
    f = hz(note)
    return fade(np.sin(2 * np.pi * f * t + depth * np.exp(-t * 6) * np.sin(2 * np.pi * f * ratio * t)) * np.exp(-t * 2.6), 0.002, 0.05) * 0.6


@lru_cache(maxsize=None)
def piano(note, dur):
    t = time(dur + 0.5)
    f = hz(note)
    out = sum(np.sin(2 * np.pi * f * k * (1 + 0.0004 * k * k) * t) / k ** 1.5 * np.exp(-t * (0.9 + 0.55 * k) * (f / 260) ** 0.4) for k in range(1, 11) if f * k < 12000)
    knock = band(noise(len(t), 5), high=900) * np.exp(-t * 70) * 0.25
    held = np.where(t < dur, 1, np.exp(-(t - dur) * 9))
    return fade((out + knock) * held, 0.002, 0.03) * 0.5


@lru_cache(maxsize=None)
def kazoo(note, dur):
    """Peigne et papier à cigarettes : nasillard, attaque par en dessous, tremble un peu."""
    env = adsr(int(dur * SR), 0.03, 0.4, 0.85, 0.05)
    t = np.arange(len(env)) / SR
    f = hz(note) * (1 - 0.05 * np.exp(-t * 26) + 0.008 * np.sin(2 * np.pi * 6.1 * t))
    phase = 2 * np.pi * np.cumsum(f) / SR
    buzz = sum(np.sin(k * phase) * np.exp(-((k * hz(note) - 1100) / 1000) ** 2) for k in range(1, 14)) + 0.5 * np.sin(phase)
    return (np.tanh(buzz * 1.6) + 0.05 * band(noise(len(t), 9), 1500, 6000)) * env * 0.4


@lru_cache(maxsize=None)
def whistle(note, dur):
    env = adsr(int(dur * SR), 0.05, 0.5, 0.85, 0.08)
    t = np.arange(len(env)) / SR
    f = hz(note) * (1 - 0.03 * np.exp(-t * 20) + 0.007 * np.sin(2 * np.pi * 5.3 * t))
    return (np.sin(2 * np.pi * np.cumsum(f) / SR) + 0.05 * band(noise(len(t), 3), 1800, 5000)) * env * 0.5


@lru_cache(maxsize=None)
def tuba(note, dur):
    return tone(note, dur, a=0.03, d=0.25, s=0.6, r=0.06, open_=520, shut=260, sweep=0.1, tilt=0.8) * 1.5


@lru_cache(maxsize=None)
def reed(note, dur):
    """Accordéon : deux lames mal accordées entre elles, exprès."""
    return tone(note, dur, a=0.02, d=0.5, s=0.85, r=0.04, open_=3200, shut=2600, sweep=0.3, detune=11, odd=True, tilt=0.7) * 0.8


# --- Batterie -----------------------------------------------------------------

@lru_cache(maxsize=None)
def drum(kind):
    if kind == "kick":
        t = time(0.32)
        body = np.sin(2 * np.pi * (48 * t + 130 / 38 * (1 - np.exp(-t * 38)))) * np.exp(-t * 11)
        return fade(np.tanh(body * 1.8) + band(noise(len(t), 1), 1500, 6000) * np.exp(-t * 180) * 0.35, 0.001)
    if kind == "snare":
        # La réverbération coupée net : toute une décennie en un coup de caisse claire.
        t = time(0.34)
        body = (np.sin(2 * np.pi * 190 * t) + 0.6 * np.sin(2 * np.pi * 285 * t)) * np.exp(-t * 26)
        room = band(noise(len(t), 2), 300, 7000) * np.where(t < 0.19, 0.42 - 0.8 * t, 0.268 * np.exp(-(t - 0.19) * 75))
        return fade(body * 0.8 + band(noise(len(t), 3), low=1200) * np.exp(-t * 20) * 0.7 + room, 0.001)
    if kind == "tap":
        t = time(0.14)
        return fade(np.sin(2 * np.pi * 215 * t) * np.exp(-t * 40) * 0.6 + band(noise(len(t), 4), low=1500) * np.exp(-t * 38) * 0.6, 0.001)
    if kind in ("hat", "open"):
        t = time(0.06 if kind == "hat" else 0.28)
        return fade(band(noise(len(t), 5), low=7500, order=4) * np.exp(-t * (75 if kind == "hat" else 12)), 0.001) * 0.6
    if kind == "crash":
        t = time(1.8)
        return fade(band(noise(len(t), 6), low=3800) * np.exp(-t * 2.6), 0.002, 0.2) * 0.55
    if kind == "clap":
        t = time(0.2)
        hits = sum(np.where(t > d, np.exp(-(t - d) * (160 if d < 0.03 else 28)), 0) for d in (0, 0.011, 0.022, 0.032))
        return fade(band(noise(len(t), 7), 800, 5000) * hits, 0.001) * 0.7
    if kind.startswith("tom"):
        f = {"1": 165, "2": 125, "3": 88}[kind[3]]
        t = time(0.42)
        return fade(np.sin(2 * np.pi * (f * t + f * 0.5 / 26 * (1 - np.exp(-t * 26)))) * np.exp(-t * 8) + band(noise(len(t), 8), 300, 4000) * np.exp(-t * 45) * 0.3, 0.001)
    if kind == "timpani":
        t = time(1.1)
        return fade(sum(np.sin(2 * np.pi * 73.4 * r * t) * g for r, g in ((1, 1), (1.5, 0.5), (1.99, 0.35), (2.44, 0.2))) * np.exp(-t * 4) * 0.6, 0.002)
    if kind == "spoon":
        t = time(0.07)
        return fade((np.sin(2 * np.pi * 2350 * t) + 0.7 * np.sin(2 * np.pi * 3710 * t)) * np.exp(-t * 85), 0.0005) * 0.5
    if kind == "block":
        t = time(0.09)
        return fade((np.sin(2 * np.pi * 820 * t) + 0.4 * np.sin(2 * np.pi * 1290 * t)) * np.exp(-t * 55), 0.0005) * 0.7
    if kind == "pan":
        # Une casserole, tout simplement.
        t = time(0.3)
        return fade(sum(np.sin(2 * np.pi * f * t) * np.exp(-t * d) for f, d in ((523, 14), (1187, 18), (1910, 22), (2740, 30))), 0.0005) * 0.3
    raise KeyError(kind)


# --- Morceaux -----------------------------------------------------------------

class Song:
    """Table de mixage circulaire : ce qui dépasse la fin revient au début."""

    def __init__(self, bpm, bars, up=0, swing=0.0):
        self.step = 15.0 / bpm  # une double croche, en secondes
        self.size = int(round(bars * 16 * self.step * SR))
        self.up, self.swing = up, swing
        self.dry = np.zeros((self.size, 2))
        self.wet = np.zeros((self.size, 2))

    def put(self, sound, step, gain=1.0, pan=0.0, room=0.15):
        """step : position en doubles croches depuis le début du morceau."""
        late = self.swing if step % 4 >= 2 else 0.0
        start = int((step + late) * self.step * SR) % self.size
        where = (start + np.arange(len(sound))) % self.size
        for side, level in ((0, np.cos((pan + 1) * np.pi / 4)), (1, np.sin((pan + 1) * np.pi / 4))):
            np.add.at(self.dry[:, side], where, sound * gain * level)
            np.add.at(self.wet[:, side], where, sound * gain * level * room)

    def beat(self, bar, pattern, kind, gain=1.0, pan=0.0, room=0.08):
        """Une mesure de batterie : 16 signes, x frappé, o faible."""
        for i, c in enumerate(pattern):
            if c in "xo":
                self.put(drum(kind), bar * 16 + i, gain * (1.0 if c == "x" else 0.45), pan, room)

    def play(self, bar, tune, voice, gain=1.0, pan=0.0, room=0.25, octave=0, echo=0.0, short=0.95):
        """Mélodie « note:croches », r pour un silence, | sans effet."""
        at = bar * 16
        for word in tune.replace("|", " ").split():
            name, _, length = word.partition(":")
            if name.startswith("r"):
                at += 2 * int(length or name[1:])
                continue
            length = 2 * int(length)
            sound = voice(midi(name) + self.up + 12 * octave, round(length * self.step * short, 4))
            self.put(sound, at, gain, pan, room)
            for i in range(1, 4 if echo else 1):
                self.put(sound, at + 3 * i, gain * echo ** i, pan + (0.5 if i % 2 else -0.5), room)
            at += length

    def master(self, target=MUSIC_LUFS, loop=True):
        # Réverbération : du bruit qui s'éteint, différent à gauche et à droite.
        t = time(1.6)
        out = band(self.dry, low=32) if not loop else self.dry
        for side in (0, 1):
            tail = band(noise(len(t), 20 + side), 250, 5500) * np.exp(-t * 4.2)
            tail /= np.sqrt((tail ** 2).sum())
            full = fftconvolve(self.wet[:, side], tail)
            wrapped = np.zeros(self.size)
            for i in range(0, len(full), self.size):
                piece = full[i:i + self.size]
                wrapped[:len(piece)] += piece
            out[:, side] = out[:, side] + wrapped
        # Moins de grave, un peu plus de présence : le thème doit passer sur de petits haut-parleurs.
        spectrum = np.fft.rfft(out, axis=0)
        f = np.fft.rfftfreq(self.size, 1 / SR)
        tilt = 1 - 0.42 / (1 + (f / 140) ** 2) + 0.35 / (1 + (2200 / np.maximum(f, 1)) ** 2)
        out = np.fft.irfft(spectrum * tilt[:, None], self.size, axis=0)
        # Écrêtage doux, réglé pour ne toucher que les attaques, puis niveau final.
        out /= np.percentile(np.abs(out), 99.7)
        out = np.tanh(out * 0.9)
        out *= 10 ** ((target - loudness(out)) / 20)
        peak = np.abs(out).max()
        if peak > 0.89:
            out = np.tanh(out / peak * 1.4) / np.tanh(1.4) * 0.89
        return out


CHORDS = {"Dm": (38, 3), "Bb": (34, 4), "F": (41, 4), "C": (36, 4), "Gm": (43, 3), "A": (33, 4), "Em": (40, 3), "D": (38, 4), "B": (35, 4), "Am": (33, 3), "G": (43, 4)}

# Le thème du jeu, en deux phrases de huit mesures.
VERSE = ["Dm", "Bb", "F", "C", "Dm", "Bb", "Gm", "A"]
VERSE_TUNE = ("r2 A4:1 D5:1 D5:2 E5:1 F5:1 | F5:3 E5:1 D5:2 Bb4:2 | r1 C5:1 F5:1 C5:1 G5:3 F5:1 | E5:4 r2 C5:1 D5:1 |"
              "F5:3 E5:1 D5:2 A4:2 | D5:3 C5:1 Bb4:2 D5:2 | Bb4:2 D5:2 G5:3 F5:1 | E5:4 C#5:2 A4:2")
CHORUS = ["Bb", "C", "Dm", "Dm", "Bb", "C", "F", "A"]
CHORUS_TUNE = ("F5:2 D5:1 F5:1 Bb5:3 A5:1 | G5:3 E5:1 C5:2 G5:2 | A5:3 G5:1 F5:2 D5:2 | A5:4 r2 D5:1 E5:1 |"
               "F5:2 D5:1 F5:1 Bb5:3 C6:1 | C6:2 Bb5:2 G5:2 E5:2 | A5:3 G5:1 F5:2 C5:2 | E5:2 G5:2 A5:4")


def notes_of(chord, low=52):
    """Accord serré au-dessus de `low`, pour que les voix bougent peu."""
    root, third = CHORDS[chord]
    return sorted(low + (root + i - low) % 12 for i in (0, third, 7))


def lead(note, dur):
    return tone(note, dur, a=0.012, d=0.5, s=0.8, r=0.12, open_=5200, shut=2600, sweep=0.35, detune=6, vibrato=0.5)


def brass(note, dur):
    return tone(note, dur, a=0.03, d=0.35, s=0.75, r=0.1, open_=4600, shut=1500, sweep=0.22, detune=8, vibrato=0.2)


def pads(song, bar, chord, gain=0.16, bars=1, open_=1500.0):
    for i, n in enumerate(notes_of(chord, 55)):
        song.put(tone(n + song.up, round(bars * 16 * song.step, 4), a=0.25, d=2, s=0.9, r=0.5, open_=open_, shut=open_, detune=9), bar * 16, gain, (i - 1) * 0.6, 0.45)


def bass(song, bar, chord, pattern="xxxxxxxx", gain=0.6, octave=0):
    """Basse en croches ; o monte d'une octave."""
    for i, c in enumerate(pattern):
        if c in "xo":
            n = CHORDS[chord][0] + song.up + 12 * octave + (12 if c == "o" else 0)
            song.put(tone(n, round(1.7 * song.step, 4), a=0.004, d=0.12, s=0.5, r=0.05, open_=1500, shut=260, sweep=0.07), bar * 16 + i * 2, gain, 0, 0.02)


def arpeggio(song, bar, chord, gain=0.14, pan=0.35, low=64):
    n = notes_of(chord, low)
    for i in range(16):
        song.put(tone(n[[0, 1, 2, 1][i % 4]] + song.up + (12 if i % 8 >= 4 else 0), round(1.2 * song.step, 4), a=0.003, d=0.09, s=0.25, r=0.06, open_=4200, shut=800, sweep=0.06), bar * 16 + i, gain * (1 if i % 4 == 0 else 0.7), pan * (-1) ** i, 0.3)


def stabs(song, bar, chord, pattern, gain=0.2):
    for i, c in enumerate(pattern):
        if c == "x":
            for k, n in enumerate(notes_of(chord, 60)):
                song.put(brass(n + song.up, round(1.6 * song.step, 4)), bar * 16 + i, gain, (k - 1) * 0.4, 0.3)


def guitars(song, bar, chord, pattern, gain=0.3):
    """X laisse sonner jusqu'à la note suivante, x étouffe."""
    hits = [i for i, c in enumerate(pattern) if c in "Xx"] + [16]
    for i, j in zip(hits, hits[1:]):
        muted = pattern[i] == "x"
        for side in (-1, 1):
            song.put(power_chord(CHORDS[chord][0] + song.up + (12 if CHORDS[chord][0] < 36 else 0), round((1 if muted else j - i) * song.step + 0.01 + side * 0.004, 4), muted), bar * 16 + i, gain, side * 0.65, 0.1)


def rock(song, bar, fill=False, ride=True, crash=False):
    song.beat(bar, "x......xx.x....." if bar % 2 else "x.....x.x.......", "kick", 0.95)
    song.beat(bar, "....x..." if fill else "....x.......x...", "snare", 0.75, 0, 0.12)
    if ride:
        song.beat(bar, "x.o.x.o.x.o.x.o.", "hat", 0.32, 0.3)
    if fill:
        for kind, spots in (("tom1", "........xx......"), ("tom2", "..........xx...."), ("tom3", "............xxxx")):
            song.beat(bar, spots, kind, 0.75, {"tom1": -0.4, "tom2": 0, "tom3": 0.4}[kind], 0.2)
    if crash:
        song.beat(bar, "x", "crash", 0.5, -0.3, 0.2)


def theme_title():
    """Écran titre : le thème en grand, sous les projecteurs."""
    s = Song(100, 24)
    for b, c in enumerate(VERSE + VERSE + CHORUS):
        pads(s, b, c, 0.17)
        arpeggio(s, b, c, 0.1 if b < 8 else 0.08)
        if b < 8:
            bass(s, b, c, "x.......", 0.55)
            if b >= 4:
                s.beat(b, "x...x...x...x...", "kick", 0.6)
        else:
            bass(s, b, c, "xxoxxxox", 0.55)
            rock(s, b, fill=b in (15, 23), crash=b in (8, 16))
        if b >= 16:
            guitars(s, b, c, "X.......X.......", 0.22)
            stabs(s, b, c, "..........x..x..", 0.13)
    s.play(0, VERSE_TUNE, lambda n, d: bell(n, max(d, 1.2)), 0.35, echo=0.4)
    s.play(8, VERSE_TUNE, lead, 0.34, echo=0.3)
    s.play(16, CHORUS_TUNE, lead, 0.36, echo=0.3)
    s.play(16, CHORUS_TUNE, brass, 0.2, octave=-1)
    return s.master()


def theme_scrap():
    """Entraînement, paliers 1 et 2 : le même thème avec ce qu'on a sous la main."""
    s = Song(112, 24, swing=0.55)
    for b, c in enumerate(VERSE + CHORUS + VERSE):
        root, third = CHORDS[c]
        low = root if root >= 36 else root + 12
        for step, n in ((0, low), (8, low - 5)):
            s.put(tuba(n, round(3.2 * s.step, 4)), b * 16 + step, 0.55, 0, 0.1)
        if b % 8 == 7:
            s.put(tuba(low - 2, round(1.8 * s.step, 4)), b * 16 + 12, 0.5, 0, 0.1)
        for step in (4, 12):
            for n in notes_of(c, 57):
                s.put(reed(n, round(1.5 * s.step, 4)), b * 16 + step, 0.13, 0.35, 0.15)
        s.beat(b, "x...x...x...x...", "spoon", 0.4, -0.4)
        s.beat(b, "..o...ox..o...ox", "spoon", 0.35, -0.3)
        s.beat(b, "....x.......x...", "pan", 0.4, 0.5, 0.15)
        s.beat(b, "x.......x.......", "kick", 0.45)
        if b % 8 == 7:
            s.beat(b, "........x.x.xxxx", "block", 0.4, 0.2)
    s.play(0, VERSE_TUNE, kazoo, 0.4, -0.1, 0.12)
    s.play(8, CHORUS_TUNE, reed, 0.42, 0.15, 0.2, octave=-1)
    s.play(8, CHORUS_TUNE, kazoo, 0.16, -0.2, 0.12, octave=-1)
    s.play(16, VERSE_TUNE, whistle, 0.36, 0.1, 0.3, octave=1)
    return s.master()


def theme_club():
    """Entraînement, paliers 3 et 4 : le montage des années 80, guitares et caisse claire."""
    s = Song(126, 32, up=2)
    order = VERSE + CHORUS + VERSE + CHORUS
    for b, c in enumerate(order):
        part = b // 8
        if part == 2:
            # Respiration : basse, charleston et arpège, la batterie revient à la fin.
            pads(s, b, c, 0.17)
            arpeggio(s, b, c, 0.13)
            bass(s, b, c, "x.x.x.xx", 0.55)
            s.beat(b, "x.......x.......", "kick", 0.8)
            s.beat(b, "x.o.x.o.x.o.x.o.", "hat", 0.25, 0.3)
            if b >= 20:
                s.beat(b, "....x.......x...", "clap", 0.5, 0, 0.2)
            if b == 23:
                s.beat(b, "x.x.x.x.xxxxxxxx", "snare", 0.5, 0, 0.12)
            continue
        bass(s, b, c, "xxxxxxxx" if part == 0 else "xxoxxxox", 0.55)
        rock(s, b, fill=b % 8 == 7, crash=b % 8 == 0)
        guitars(s, b, c, "X..xx.xxX..xx.xx" if part == 0 else "X.....X...X.....", 0.26)
        if part:
            pads(s, b, c, 0.12)
            stabs(s, b, c, "......x.....x...", 0.14)
    s.play(0, VERSE_TUNE, lead, 0.46, echo=0.28)
    s.play(8, CHORUS_TUNE, brass, 0.50, octave=-1)
    s.play(8, CHORUS_TUNE, lead, 0.22, echo=0.25)
    s.play(16, VERSE_TUNE, lambda n, d: bell(n, max(d, 0.9)), 0.42, echo=0.45)
    s.play(24, CHORUS_TUNE, lead, 0.48, echo=0.28)
    s.play(24, CHORUS_TUNE, brass, 0.31, octave=-1)
    return s.master()


def theme_future():
    """Entraînement, paliers 5 et 6 : le thème refait par une machine sûre d'elle."""
    s = Song(120, 28, up=-2)
    order = VERSE + CHORUS + VERSE[:4] + CHORUS
    chirp = lambda n, d: tone(n, d, a=0.004, d=0.18, s=0.45, r=0.08, open_=6500, shut=1400, sweep=0.09, odd=True, vibrato=0.15)
    for b, c in enumerate(order):
        rest = 16 <= b < 20
        arpeggio(s, b, c, 0.15, 0.6)
        pads(s, b, c, 0.17, open_=1100.0 if rest else 1900.0)
        s.beat(b, "x...x...x...x..." if not rest else "x...............", "kick", 0.85)
        if not rest:
            bass(s, b, c, ".x.x.x.x", 0.62)
            s.beat(b, "....x.......x...", "clap", 0.55, 0, 0.2)
            s.beat(b, "..x...x...x...x.", "open", 0.22, 0.25)
            s.beat(b, "xoxoxoxoxoxoxoxo", "hat", 0.14, -0.3)
        else:
            bass(s, b, c, "x.......", 0.6)
        if b in (15, 27):
            s.beat(b, "........x.x.xxxx", "tom1", 0.5, 0.2, 0.2)
        if b in (0, 8, 20):
            s.beat(b, "x", "crash", 0.4, 0.3, 0.25)
    s.play(0, VERSE_TUNE, chirp, 0.40, echo=0.4, short=0.7)
    s.play(8, CHORUS_TUNE, lead, 0.31, echo=0.3)
    s.play(8, CHORUS_TUNE, chirp, 0.19, octave=-1, short=0.7)
    s.play(20, CHORUS_TUNE, chirp, 0.35, echo=0.4, short=0.8)
    s.play(20, CHORUS_TUNE, brass, 0.24, octave=-1)
    return s.master()


def theme_work():
    """Déménagements Lapoigne : une polka qui monte les cartons."""
    s = Song(124, 24)
    a = ["F", "F", "C", "F", "Bb", "F", "C", "F"]
    b_ = ["Dm", "Dm", "A", "Dm", "Gm", "Dm", "C", "C"]
    tune_a = ("F4:1 A4:1 C5:1 A4:1 F4:1 A4:1 C5:2 | F5:1 E5:1 D5:1 C5:1 A4:2 C5:2 | Bb4:1 G4:1 E4:1 G4:1 Bb4:1 D5:1 C5:2 | A4:1 C5:1 A4:1 G4:1 F4:2 r2 |"
              "D5:1 D5:1 F5:1 D5:1 Bb4:1 D5:1 F5:2 | C5:1 C5:1 F5:1 C5:1 A4:2 F4:2 | E4:1 G4:1 Bb4:1 D5:1 C5:1 Bb4:1 G4:1 E4:1 | F4:2 A4:2 F4:2 r2")
    tune_b = ("D4:2 F4:1 A4:1 D5:3 A4:1 | F5:1 E5:1 D5:1 E5:1 F5:2 D5:2 | C#5:2 E5:1 C#5:1 A4:3 G4:1 | F4:1 G4:1 A4:1 F4:1 D4:2 r2 |"
              "G4:2 Bb4:1 D5:1 G5:3 F5:1 | F5:1 E5:1 D5:1 C5:1 A4:2 D5:2 | C5:1 C5:1 E5:1 C5:1 G5:2 E5:2 | C5:2 D5:2 E5:2 r2")
    for b, c in enumerate(a + b_ + a):
        low = CHORDS[c][0] if CHORDS[c][0] >= 36 else CHORDS[c][0] + 12
        for step, n in ((0, low), (4, low - 5), (8, low), (12, low - 5)):
            s.put(tuba(n, round(2 * s.step, 4)), b * 16 + step, 0.5, 0, 0.08)
        for step in (2, 6, 10, 14):
            for n in notes_of(c, 57):
                s.put(reed(n, round(1.1 * s.step, 4)), b * 16 + step, 0.12, 0.3, 0.12)
        s.beat(b, "x...x...x...x...", "kick", 0.4)
        s.beat(b, "..x...x...x...x.", "tap", 0.32, -0.15)
        s.beat(b, "x.oox.oox.oox.oo", "block", 0.16, 0.45)
        if b % 8 == 7:
            s.beat(b, "............x...", "pan", 0.6, -0.4, 0.2)
    s.play(0, tune_a, lambda n, d: tone(n, d, a=0.015, d=0.4, s=0.8, r=0.05, open_=2600, shut=2000, odd=True, vibrato=0.2), 0.36, -0.15, 0.15, octave=1, short=0.7)
    s.play(8, tune_b, reed, 0.30, 0.2, 0.15, octave=0, short=0.85)
    s.play(16, tune_a, kazoo, 0.26, -0.1, 0.12, short=0.8)
    s.play(16, tune_a, whistle, 0.14, 0.25, 0.25, octave=2, short=0.7)
    return s.master()


def theme_fight():
    """Combat : un riff têtu, peu de mélodie, pour laisser la place aux coups."""
    s = Song(136, 28)
    riff = ["Em"] * 4 + ["C", "D", "Em", "Em"]
    order = riff + riff + ["Em"] * 4 + ["C", "D", "Em", "B"] * 2
    for b, c in enumerate(order):
        drums_only = 16 <= b < 20
        if drums_only:
            s.beat(b, "x...x...x...x...", "kick", 0.9)
            s.beat(b, "..x..x....x..x..", "tom2", 0.55, -0.3, 0.2)
            s.beat(b, "......xx......xx" if b % 2 else ".......x.......x", "tom3", 0.6, 0.3, 0.2)
            s.beat(b, "x.o.x.o.x.o.x.o.", "hat", 0.25, 0.3)
            bass(s, b, "Em", "x.xx.x.x", 0.6)
            if b == 19:
                s.beat(b, "x.x.x.x.xxxxxxxx", "snare", 0.55, 0, 0.12)
            continue
        bass(s, b, c, "xxxoxxox", 0.6)
        guitars(s, b, c, ("X..xx.X...xxX.x." if b % 2 == 0 else "X..xx.X.X...X...") if c == "Em" else "X.....X.....X...", 0.32)
        rock(s, b, fill=b % 8 == 7 and b < 16 or b == 27, crash=b in (0, 8, 20))
        if b >= 8:
            stabs(s, b, c, "x.....x........." if c != "Em" else "..........x.x...", 0.16)
        if b >= 20:
            pads(s, b, c, 0.14)
    s.play(20, "E5:6 D5:2 | F#5:6 D5:2 | G5:4 F#5:2 E5:2 | D#5:4 B4:4 | E5:6 G5:2 | A5:6 F#5:2 | G5:4 B5:4 | B5:4 A5:2 F#5:2", lead, 0.36, echo=0.25)
    return s.master()


def theme_belt():
    """Championnat : timbales, chœur de cuivres et le refrain du thème, plus vite."""
    s = Song(140, 28, up=2)
    order = ["Dm", "Dm", "Bb", "A"] + CHORUS + VERSE + CHORUS
    for b, c in enumerate(order):
        if b < 4:
            pads(s, b, c, 0.24, open_=2200.0)
            s.beat(b, "x.....x.x......." if b < 3 else "x.x.x.x.xxxxxxxx", "timpani", 0.6, 0, 0.3)
            stabs(s, b, c, "x.......x..x....", 0.22)
            bass(s, b, c, "x...x...", 0.55)
            continue
        bass(s, b, c, "xxoxxoxo", 0.58)
        rock(s, b, fill=b in (11, 19, 27), crash=b in (4, 12, 20))
        guitars(s, b, c, "X..xx.xxX..xx.xx" if 12 <= b < 20 else "X.....X.X.....X.", 0.27)
        pads(s, b, c, 0.16)
        s.beat(b, "x...............", "timpani", 0.35, 0, 0.3)
        if b >= 12:
            arpeggio(s, b, c, 0.08)
    s.play(4, CHORUS_TUNE, brass, 0.52, octave=-1)
    s.play(4, CHORUS_TUNE, brass, 0.29, 0.2)
    s.play(12, VERSE_TUNE, lead, 0.43, echo=0.25)
    s.play(20, CHORUS_TUNE, lead, 0.46, echo=0.25)
    s.play(20, CHORUS_TUNE, brass, 0.43, octave=-1)
    return s.master()


def theme_farewell():
    """Création et retraite : le thème au piano, la salle vide, on éteint les lumières."""
    s = Song(76, 16)
    for b, c in enumerate(VERSE + CHORUS):
        root, _ = CHORDS[c]
        n = notes_of(c, 50)
        for i, k in enumerate([root + 12, n[0], n[1], n[2], n[1] + 12, n[2], n[1], n[0]]):
            s.put(piano(k, round(2.6 * s.step, 4)), b * 16 + i * 2, 0.34 if i == 0 else 0.22, -0.25, 0.4)
        pads(s, b, c, 0.07 if b < 8 else 0.12, open_=1000.0)
        if b >= 8:
            bass(s, b, c, "x.......", 0.3)
    s.play(0, VERSE_TUNE, piano, 0.43, 0.15, 0.45)
    s.play(8, CHORUS_TUNE, piano, 0.40, 0.15, 0.45, octave=-1)
    s.play(8, CHORUS_TUNE, whistle, 0.09, 0, 0.6)
    return s.master()


def jingle(bpm, bars, seconds, build, up=0):
    """Court morceau sans boucle : on compose large, on coupe en fondu."""
    s = Song(bpm, bars, up)
    build(s)
    return fade_out(s.master(JINGLE_LUFS, False)[:int(seconds * SR)])


def fade_out(x, seconds=0.6):
    n = int(seconds * SR)
    x = x.copy()
    x[-n:] *= np.linspace(1, 0, n)[:, None] ** 1.5
    return x


def win(s):
    for step, c in ((0, "Bb"), (6, "C"), (12, "D")):
        guitars(s, 0, c, "." * step + "X" + "." * (15 - step), 0.3)
        stabs(s, 0, c, "." * step + "x", 0.25)
        s.put(drum("snare" if step else "kick"), step, 0.8)
    for n in notes_of("D", 55) + notes_of("D", 67):
        s.put(brass(n, 1.1), 12, 0.16, 0, 0.4)
    s.put(drum("crash"), 12, 0.6)
    s.play(0, "F5:2 G5:1 E5:1 r2 F#5:1 A5:1 D6:5", lead, 0.34, echo=0.3)


def lose(s):
    # Trombone dépité : quatre notes qui descendent, la dernière s'affaisse.
    for i, name in enumerate(("F4", "E4", "Eb4")):
        s.put(brass(midi(name) - 12, 0.34), i * 5, 0.6, 0, 0.2)
        s.put(tuba(midi(name) - 24, 0.3), i * 5, 0.4)
    env = adsr(int(1.1 * SR), 0.03, 1, 0.8, 0.2)
    t = np.arange(len(env)) / SR
    f = hz(midi("D3")) * (1 - 0.055 * t + 0.02 * np.sin(2 * np.pi * 5 * t))
    phase = 2 * np.pi * np.cumsum(f) / SR
    s.put(sum(np.sin(k * phase) / k for k in range(1, 12)) * env * 0.4, 15, 0.7, 0, 0.2)
    s.put(tuba(midi("D2"), 1.0), 15, 0.4)
    s.put(drum("pan"), 28, 0.5, 0.3)


def crown(s):
    for b, c in enumerate(["Bb", "C", "D"]):
        guitars(s, b, c, "X.....X.X......." if b < 2 else "X" + "." * 15, 0.26)
        pads(s, b, c, 0.2, open_=2400.0)
        bass(s, b, c, "xxxxxxxx" if b < 2 else "x", 0.5)
        rock(s, b, crash=True) if b < 2 else s.beat(b, "x", "crash", 0.7)
        s.beat(b, "x.....x.x.xxxxxx" if b < 2 else "x", "timpani", 0.5, 0, 0.3)
    s.play(0, "F5:2 D5:1 F5:1 Bb5:3 A5:1 | G5:2 E5:1 G5:1 C6:3 Bb5:1 | A5:1 D6:7", brass, 0.32)
    s.play(0, "F5:2 D5:1 F5:1 Bb5:3 A5:1 | G5:2 E5:1 G5:1 C6:3 Bb5:1 | A5:1 D6:7", lead, 0.3, echo=0.3)


def raise_(s):
    s.play(0, "C5:1 F5:1 A5:1 C6:4", lambda n, d: bell(n, max(d, 0.7)), 0.5, echo=0.3)
    s.play(0, "F4:1 A4:1 C5:1 F5:4", brass, 0.3)
    s.put(drum("block"), 0, 0.4)


def trophy(s):
    s.put(drum("timpani"), 0, 0.5, 0, 0.3)
    s.play(0, "F4:1 F4:1 Bb4:2 D5:1 F5:5", brass, 0.36)
    s.play(0, "D4:1 D4:1 F4:2 Bb4:1 D5:5", brass, 0.22, 0.3)
    for i, n in enumerate((70, 74, 77, 82, 86)):
        s.put(bell(n, 1.0), 10 + i, 0.2, (i - 2) * 0.3, 0.4)


MUSIC = {"titre": theme_title, "systeme_d": theme_scrap, "club": theme_club, "futur": theme_future, "travail": theme_work,
         "combat": theme_fight, "championnat": theme_belt, "adieux": theme_farewell}
JINGLES = {"victoire": lambda: jingle(120, 3, 3.6, win), "defaite": lambda: jingle(116, 4, 4.0, lose),
           "ceinture": lambda: jingle(112, 5, 6.8, crown), "promotion": lambda: jingle(132, 2, 2.2, raise_),
           "trophee": lambda: jingle(126, 2, 2.9, trophy)}


# --- Bruitages ----------------------------------------------------------------

def thump(low=60, drop=90, decay=16, click=0.3, bright=2500, seconds=0.3, seed=0):
    """Choc sourd : une note qui tombe et un peu de peau."""
    t = time(seconds)
    body = np.sin(2 * np.pi * (low * t + drop / 40 * (1 - np.exp(-t * 40)))) * np.exp(-t * decay)
    return body + band(noise(len(t), seed), 200, bright) * np.exp(-t * decay * 3.2) * click * 2


def swish(low, high, seconds=0.22, seed=0, peak=0.45):
    t = time(seconds)
    u = t / seconds
    env = np.where(u < peak, u / peak, (1 - u) / (1 - peak)) ** 2
    return band(noise(len(t), seed), low, high) * env


def ping(partials, seconds):
    """Métal frappé : (fréquence, gain, amortissement)."""
    t = time(seconds)
    return sum(np.sin(2 * np.pi * f * t) * g * np.exp(-t * d) for f, g, d in partials)


def voice(pitch, seconds, formants, rough=0.0, seed=0):
    """Voix ou animal : un bourdon passé dans quelques résonances. pitch : hauteur selon l'avancée, de 0 à 1."""
    t = time(seconds)
    f = np.array([pitch(u) for u in t / seconds])
    phase = np.cumsum(f) / SR
    source = 2 * (phase % 1) - 1 + rough * noise(len(t), seed)
    return sum(band(source, c * 0.82, c * 1.2) * g for c, g in formants)


def hump(n, attack=0.15, power=1.0):
    u = np.arange(n) / n
    return (np.minimum(u / attack, 1) * np.minimum((1 - u) / (1 - attack), 1)) ** power


def boxing_bell(strikes, gap=0.32):
    one = ping(((612, 1, 2.4), (1228, 0.7, 3.4), (1734, 0.55, 4.5), (2467, 0.4, 7), (3650, 0.25, 12)), 1.6)
    one[:300] += noise(300, 1) * np.linspace(0.8, 0, 300)
    return mix(*[(one, i * gap, 1) for i in range(strikes)])


def crowd(seconds, seed, low, high, loop=False):
    """Foule : beaucoup de voix à la fois, donc du bruit dans les formants, qui ondule."""
    rng = np.random.default_rng(seed)
    extra = int(0.5 * SR) if loop else 0
    n = int(seconds * SR) + extra
    t = np.arange(n) / SR
    out = np.zeros(n)
    for _ in range(14):
        c = rng.uniform(low, high)
        wob = 0.6 + 0.4 * np.sin(2 * np.pi * rng.uniform(0.25, 2.2) * t + rng.uniform(0, 6))
        out += band(noise(n, int(rng.integers(1e6))), c * 0.8, c * 1.25) * wob * (low / c) ** 0.5
    if loop:
        # Fin fondue dans le début à puissance constante.
        k = np.linspace(0, np.pi / 2, extra)
        out[:extra] = out[:extra] * np.sin(k) + out[-extra:] * np.cos(k)
        out = out[:-extra]
    return out


def claps(times, seed=0):
    parts = []
    for i, at in enumerate(times):
        t = time(0.07)
        parts.append((band(noise(len(t), seed + i), 900 + 130 * (i % 4), 3200 + 300 * (i % 3)) * np.exp(-t * 70), at, 0.8 + 0.2 * (i % 2)))
    return mix(*parts)


def bark(at=0.0):
    x = voice(lambda u: 420 - 190 * u, 0.13, ((700, 1), (1500, 0.8), (2600, 0.3)), 0.5)
    return x * hump(len(x), 0.1)


def cluck(f=640, seconds=0.09):
    x = voice(lambda u: f * (1 + 0.5 * np.sin(np.pi * u)), seconds, ((1100, 1), (2300, 0.8), (3400, 0.4)), 0.3)
    return x * hump(len(x), 0.2)


def step(low, high, decay=55, body=0.4, seed=0):
    t = time(0.11)
    return band(noise(len(t), seed), low, high) * np.exp(-t * decay) + body * np.sin(2 * np.pi * 85 * t) * np.exp(-t * 45)


def breath(seconds=0.9, inward=False):
    x = band(noise(int(seconds * SR), 3), 900, 3800 if inward else 2400)
    return x * hump(len(x), 0.6 if inward else 0.2, 1.4)


def servo(a, b, seconds=0.5):
    t = time(seconds)
    f = a + (b - a) * (t / seconds)
    return (np.sin(2 * np.pi * np.cumsum(f) / SR) + 0.5 * np.sign(np.sin(2 * np.pi * np.cumsum(f * 0.5) / SR)) * 0.4 + 0.15 * band(noise(len(t), 1), 2000, 6000)) * hump(len(t), 0.2)


def splash(seed=0, seconds=0.42):
    t = time(seconds)
    drops = sum(np.where(t > d, np.sin(2 * np.pi * (f * (t - d) + 900 * (t - d) ** 2)) * np.exp(-(t - d) * 60), 0) for d, f in ((0.08, 700), (0.15, 950), (0.23, 820)))
    return band(noise(len(t), seed), 500, 5000) * np.exp(-t * 11) * np.minimum(1, t * 90) + 0.25 * drops


def zap(a, b, seconds=0.3, wob=38):
    t = time(seconds)
    f = a + (b - a) * (t / seconds) ** 0.5
    return np.tanh(2 * np.sin(2 * np.pi * np.cumsum(f) / SR + 2.5 * np.sin(2 * np.pi * wob * t))) * np.exp(-t * 9)


def boing(seconds=0.5):
    t = time(seconds)
    f = 190 + 70 * np.sin(2 * np.pi * 13 * t) * np.exp(-t * 5) + 130 * t
    return (np.sin(2 * np.pi * np.cumsum(f) / SR) + 0.4 * np.sin(4 * np.pi * np.cumsum(f) / SR)) * np.exp(-t * 7)


def grunt():
    x = voice(lambda u: 128 + 30 * np.sin(np.pi * u) - 25 * u, 0.24, ((520, 1), (1050, 0.6), (2500, 0.15)), 0.35)
    return x * hump(len(x), 0.12)


def coins():
    return mix(*[(ping(((2900 + 260 * (i % 3), 1, 22), (4700 + 190 * (i % 4), 0.6, 30), (6900, 0.3, 40)), 0.22), at, 0.7) for i, at in enumerate((0, 0.06, 0.1, 0.17, 0.21, 0.29))])


def cat():
    x = voice(lambda u: 520 + 260 * np.sin(np.pi * u ** 0.7), 0.55, ((900, 1), (1900, 0.8), (3200, 0.3)), 0.08)
    return x * hump(len(x), 0.25)


def gull():
    parts = []
    for i in range(3):
        x = voice(lambda u: 1250 - 420 * u, 0.2, ((1500, 1), (2900, 0.7)), 0.15, i)
        parts.append((x * hump(len(x), 0.2), i * 0.24, 1 - 0.2 * i))
    return mix(*parts)


def cluster():
    """Le piano touche le camion un peu vite."""
    return mix(*[(piano(n, 0.9), 0.012 * i, 0.5) for i, n in enumerate((33, 40, 41, 46, 53, 58, 59, 64))], (thump(55, 60, 14), 0, 0.8))


SFX = {
    # Combat
    "coup_leger": lambda: thump(105, 120, 34, 0.55, 3600, 0.16, 1),
    "coup_moyen": lambda: thump(82, 140, 24, 0.55, 3200, 0.24, 2),
    "coup_lourd": lambda: np.tanh(mix((thump(56, 170, 13, 0.6, 3000, 0.42, 3), 0, 1.5), (swish(300, 2500, 0.1, 4), 0, 0.5))),
    "coup_corps": lambda: thump(64, 70, 20, 0.25, 900, 0.28, 5),
    "garde": lambda: thump(140, 60, 42, 0.5, 1500, 0.13, 6),
    "esquive": lambda: swish(700, 3400, 0.2, 7),
    "chute": lambda: np.tanh(mix((thump(44, 90, 9, 0.35, 1200, 0.6, 8), 0, 1.3), (thump(58, 50, 16, 0.3, 1500, 0.3, 9), 0.17, 0.7))),
    "compte": lambda: thump(120, 40, 36, 0.6, 2600, 0.16, 10),
    "cloche": lambda: boxing_bell(1),
    "cloche_fin": lambda: boxing_bell(3),
    "foule": lambda: crowd(8, 11, 260, 1300, True),
    "clameur": lambda: (lambda x: x * hump(len(x), 0.12, 1.3))(crowd(2.6, 12, 500, 2300)),
    "ooh": lambda: (lambda x: x * hump(len(x), 0.25, 1.2))(crowd(1.3, 13, 280, 750) + 0.35 * voice(lambda u: 215 - 40 * u, 1.3, ((430, 1), (800, 0.5)), 0.6, 2)),
    "deux_fideles": lambda: claps([0, 0.13, 0.27, 0.41, 0.52, 0.70, 0.83, 1.04, 1.12, 1.42], 30),
    "toux": lambda: mix(*[((lambda x: x * hump(len(x), 0.08))(voice(lambda u: 170 - 50 * u, 0.16, ((620, 1), (1300, 0.7), (2700, 0.3)), 1.6, i)), i * 0.26, 1 - 0.3 * i) for i in range(2)]),
    "consigne": lambda: np.tanh(1.6 * mix(*[((lambda x: x * hump(len(x), 0.12))(voice(lambda u, a=a, b=b: a + b * np.sin(np.pi * u), s, ((640, 1), (1180, 0.8), (2600, 0.3)), 0.5, i)), d, k) for i, (d, s, a, b, k) in enumerate(((0, 0.13, 190, 45, 0.8), (0.17, 0.3, 235, 60, 1)))])),
    "flash": lambda: mix((step(2500, 9000, 130, 0), 0, 1), (step(1800, 7000, 90, 0, 1), 0.05, 0.6)),
    "tampon": lambda: np.tanh(mix((thump(48, 150, 11, 0.7, 4000, 0.5, 14), 0, 1.4), (swish(400, 5000, 0.3, 15, 0.9), 0, 0.0))),
    # Interface
    "clic": lambda: ping(((1150, 1, 95), (1900, 0.4, 130)), 0.06) + 0.3 * step(1500, 6000, 160, 0)[:int(0.06 * SR)],
    "achat": lambda: mix((step(900, 6000, 60, 0.3), 0, 0.7), (ping(((2093, 1, 7), (4190, 0.5, 9), (6290, 0.2, 14)), 0.7), 0.07, 0.8), (step(1200, 5000, 60, 0.3, 2), 0.04, 0.5)),
    "paie": coins,
    "evenement": lambda: mix((step(500, 4000, 50, 0.6, 12), 0, 0.7), (ping(((1568, 1, 6), (3136, 0.4, 9), (4210, 0.25, 13)), 0.8), 0.09, 0.8), (ping(((2093, 1, 6), (4186, 0.35, 9)), 0.8), 0.22, 0.6)),
    # Entraînement
    "effort": grunt,
    "sac": lambda: thump(72, 60, 24, 0.35, 1300, 0.26, 20),
    "poule": lambda: mix((cluck(), 0, 0.8), (cluck(600), 0.15, 0.7), (cluck(820, 0.2), 0.3, 1)),
    "hache": lambda: mix((step(500, 4500, 60, 0.9, 3), 0, 1.2), (ping(((340, 1, 38), (560, 0.7, 45), (910, 0.4, 60)), 0.2), 0, 0.8)),
    "fer": lambda: ping(((780, 1, 16), (1320, 0.8, 20), (2210, 0.5, 26), (3490, 0.3, 34)), 0.32),
    "fonte": lambda: mix((thump(52, 60, 14, 0.4, 2000, 0.4, 21), 0, 1), (ping(((410, 1, 11), (930, 0.6, 15), (1710, 0.4, 20)), 0.5), 0, 0.5)),
    "verin": lambda: mix((swish(1200, 7000, 0.5, 22, 0.15), 0, 0.8), (servo(90, 150, 0.45), 0, 0.5)),
    "servo": lambda: servo(260, 520, 0.42),
    "corde": lambda: mix((swish(900, 5000, 0.13, 23, 0.8), 0, 0.5), (step(1500, 7000, 100, 0.35, 4), 0.11, 1)),
    "pas_herbe": lambda: step(600, 3200, 48, 0.35, 5),
    "pas_piste": lambda: step(400, 2200, 65, 0.6, 6),
    "pas_bois": lambda: step(250, 1500, 48, 0.9, 7),
    "pas_neige": lambda: swish(1400, 5200, 0.16, 24, 0.3),
    "pas_sourd": lambda: thump(58, 20, 26, 0.2, 700, 0.2, 25),
    "poire": lambda: thump(150, 50, 48, 0.5, 2200, 0.11, 26),
    "rafale": lambda: swish(250, 1500, 1.5, 27),
    "mouette": gull,
    "bip": lambda: fade(ping(((988, 1, 14), (1976, 0.25, 20)), 0.14)),
    "chat": cat,
    "chien": lambda: mix((bark(), 0, 1), (bark(), 0.2, 0.8)),
    "sonnette": lambda: mix(*[(ping(((2350, 1, 11), (3560, 0.6, 14)), 0.4), 0.07 * i, 0.7) for i in range(5)]),
    "pedale": lambda: step(1800, 6000, 120, 0.15, 8),
    "plouf": splash,
    "clarine": lambda: ping(((690, 1, 9), (1130, 0.6, 13), (1840, 0.35, 18)), 0.5),
    "inspire": lambda: breath(0.9, True),
    "souffle": breath,
    "drap": lambda: swish(300, 2200, 0.45, 28, 0.3),
    "balle": lambda: thump(210, 120, 40, 0.3, 2500, 0.14, 29),
    "canon": lambda: mix((thump(130, 260, 30, 0.6, 3000, 0.2, 31), 0, 1), (swish(500, 3000, 0.25, 32, 0.1), 0.02, 0.4)),
    "drone": lambda: servo(410, 640, 0.35),
    "pattes": lambda: mix((step(700, 4800, 75, 0.6, 9), 0, 1.2), (thump(120, 60, 40, 0.3, 2000, 0.14, 33), 0, 0.6)),
    "laser": lambda: zap(420, 160, 0.4, 24),
    "laser_choc": lambda: zap(1300, 260, 0.35),
    "ressort": lambda: mix((boing(), 0, 0.7), (thump(80, 90, 22, 0.4, 2500, 0.25, 34), 0.0, 0.9)),
    "champ": lambda: mix((zap(240, 70, 0.5, 17), 0, 0.8), (thump(50, 90, 12, 0.3, 1500, 0.4, 35), 0, 1)),
    "croque": lambda: mix(*[(step(1500, 6500, 95, 0.1, 40 + i), d, 0.8) for i, d in enumerate((0, 0.05, 0.09, 0.21, 0.27))]),
    "caisse": lambda: mix((thump(66, 50, 18, 0.5, 2200, 0.32, 36), 0, 1), (step(300, 1600, 40, 0.5, 11), 0.09, 0.5)),
    "piano": cluster,
    # Dialogues d'arrivée
    "ampoule": lambda: mix(*[(zap(118, 100, 0.09 + 0.05 * (i % 3), 50), d, 0.7) for i, d in enumerate((0, 0.12, 0.31, 0.38, 0.62))], *[(step(3000, 9000, 150, 0, 50 + i), d, 0.6) for i, d in enumerate((0, 0.12, 0.38))]),
    "cles": lambda: mix(*[(ping(((2650 + 310 * (i % 3), 1, 24), (4100 + 270 * (i % 2), 0.7, 30), (6900, 0.3, 40)), 0.25), d, 0.8 - 0.1 * i) for i, d in enumerate((0, 0.05, 0.11, 0.19, 0.3))]),
}


# --- Sortie -------------------------------------------------------------------

def save_wav(path, x):
    x = np.atleast_2d(x.T).T
    with wave.open(str(path), "wb") as f:
        f.setnchannels(x.shape[1])
        f.setsampwidth(2)
        f.setframerate(SR)
        f.writeframes((np.clip(x, -1, 1) * 32767).astype("<i2").tobytes())


def save_ogg(name, x):
    raw = OUT / (name + ".tmp.wav")
    save_wav(raw, x)
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", raw, "-map_metadata", "-1", "-fflags", "+bitexact", "-flags:a", "+bitexact",
                    "-c:a", "libvorbis", "-q:a", "3", OUT / (name + ".ogg")], check=True)
    raw.unlink()


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    wanted = sys.argv[1:] or [*MUSIC, *JINGLES, *SFX]
    for name in wanted:
        if name in SFX:
            x = band(SFX[name](), low=35)
            # La boucle de foule ne doit surtout pas être fondue aux bords.
            x = x if name == "foule" else fade(x, 0.001, 0.015)
            save_wav(OUT / (name + ".wav"), x / np.abs(x).max() * SFX_PEAK)
        else:
            x = (MUSIC.get(name) or JINGLES[name])()
            save_ogg(name, x)
            print(f"{name} : {len(x) / SR:.1f} s, {loudness(x):.1f} LUFS, crête {20 * np.log10(np.abs(x).max()):.1f} dB")


if __name__ == "__main__":
    main()
