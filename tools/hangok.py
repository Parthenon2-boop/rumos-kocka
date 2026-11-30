"""Rumos Kocka – a hangok és a zene előállítása programból (saját szerzemény, nincs külső minta).

    python tools/hangok.py      ->  audio/*.wav
"""
import os
import wave

import numpy as np

SR = 22050
KI = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "audio")
rng = np.random.default_rng(7)


def t_(mp):
    return np.arange(int(SR * mp)) / SR


def burok(n, fel=0.01, le=0.3, hossz=None):
    """attack + exponenciális lecsengés"""
    t = np.arange(n) / SR
    a = np.minimum(t / max(fel, 1e-4), 1.0)
    return a * np.exp(-t / max(le, 1e-4))


def alul(x, hatar):
    """aluláteresztő szűrő FFT-vel"""
    X = np.fft.rfft(x)
    f = np.fft.rfftfreq(len(x), 1 / SR)
    X *= 1 / (1 + (f / hatar) ** 4)
    return np.fft.irfft(X, len(x))


def zengetes(x, ido=1.6, keveres=0.3):
    n = int(SR * ido)
    imp = rng.standard_normal(n) * np.exp(-np.arange(n) / SR * 4.5 / ido)
    imp = alul(imp, 3500)
    imp /= np.sqrt(np.sum(imp ** 2)) + 1e-9
    L = len(x) + n
    y = np.fft.irfft(np.fft.rfft(x, L) * np.fft.rfft(imp, L), L)
    return np.concatenate([x, np.zeros(n)]) * (1 - keveres) + y * keveres


def fureszfog(f, t, reszek=12):
    y = np.zeros_like(t)
    for k in range(1, reszek + 1):
        if f * k > SR / 2:
            break
        y += np.sin(2 * np.pi * f * k * t) / k
    return y


def hangszer_kurt(f, mp):
    t = t_(mp)
    vib = 1 + 0.004 * np.sin(2 * np.pi * 5.2 * t) * np.minimum(t / 0.4, 1)
    y = fureszfog(f, t * vib, 10)
    y = alul(y, 1400 + 400 * np.sin(1))
    e = np.minimum(t / 0.08, 1) * np.minimum((mp - t) / 0.25, 1)
    return y * e


def ment(nev, x, cel=0.85):
    x = np.asarray(x, dtype=np.float64)
    m = np.max(np.abs(x)) + 1e-9
    x = x / m * cel
    d = (np.clip(x, -1, 1) * 32767).astype("<i2")
    os.makedirs(KI, exist_ok=True)
    with wave.open(os.path.join(KI, nev + ".wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(d.tobytes())


def hz(midi):
    return 440.0 * 2 ** ((midi - 69) / 12)


# ── Hanghatások ─────────────────────────────────────────────

def harmonika(f, mp, fenyes=2200):
    """nádsípos, kicsit lebegő hang (két, enyhén elhangolt fűrészfog)"""
    t = t_(mp)
    y = fureszfog(f * 0.997, t, 10) + fureszfog(f * 1.003, t, 10)
    y = alul(y, fenyes)
    e = np.minimum(t / 0.03, 1) * np.minimum(np.maximum(mp - t, 0) / 0.06, 1)
    return y * e


def kurt():
    """bocsmani síp: két emelkedő hang"""
    darab = []
    for m, d in [(79, 0.18), (84, 0.45)]:
        t = t_(d)
        f = hz(m) * (1 + 0.01 * np.sin(2 * np.pi * 7 * t))
        y = np.sin(2 * np.pi * np.cumsum(f) / SR) + alul(rng.standard_normal(len(t)), 4000) * 0.08
        darab.append(y * np.minimum(t / 0.02, 1) * np.minimum((d - t) / 0.05, 1))
    return zengetes(np.concatenate(darab), 1.2, 0.25)


def dob():
    """kockák zörgése a bőrpohárban, aztán gurulás az asztalon"""
    hossz = 0.75
    y = np.zeros(int(SR * hossz))
    for k in range(26):
        ido = rng.uniform(0, 0.42) if k < 18 else rng.uniform(0.45, 0.7)
        t = t_(0.03)
        f = rng.uniform(1800, 3800) if k < 18 else rng.uniform(900, 1600)
        h = np.sin(2 * np.pi * f * t) * np.exp(-t * 180) + alul(rng.standard_normal(len(t)), 5000) * np.exp(-t * 250) * 0.6
        i = int(SR * ido)
        y[i:i + len(h)] += h[: len(y) - i] * (0.6 if k < 18 else 1.0)
    return zengetes(y, 0.6, 0.15)


def erme():
    t = t_(0.6)
    y = np.zeros_like(t)
    for f, a in [(2637, 1.0), (3951, 0.5), (5274, 0.3)]:
        y += a * np.sin(2 * np.pi * f * t) * np.exp(-t * 9)
    t2 = np.clip(t - 0.07, 0, None)
    y += (t >= 0.07) * 0.6 * np.sin(2 * np.pi * 3136 * t2) * np.exp(-t2 * 12)
    return zengetes(y * np.minimum(t / 0.002, 1), 0.8, 0.2)


def agyu():
    """ágyúdörej: mély lökés + zaj"""
    t = t_(1.6)
    f = 38 + 90 * np.exp(-t * 14)
    y = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 3.5)
    y += alul(rng.standard_normal(len(t)), 700) * np.exp(-t * 6) * 0.9
    y += alul(rng.standard_normal(len(t)), 3000) * np.exp(-t * 40) * 0.5
    return zengetes(y, 1.8, 0.3)


def siker():
    """érmék csörgése + harmonika-akkord"""
    y = np.zeros(int(SR * 1.6))
    for k in range(7):
        e = erme()[: int(SR * 0.5)] * rng.uniform(0.5, 1.0)
        i = int(SR * (k * 0.07 + rng.uniform(0, 0.03)))
        y[i:i + len(e)] += e[: len(y) - i]
    ak = sum(harmonika(hz(m), 1.2) for m in [62, 66, 69, 74])
    ak = np.concatenate([np.zeros(int(SR * 0.2)), ak])[: len(y)]
    y[: len(ak)] += ak * 0.25 * np.exp(-np.arange(len(ak)) / SR * 1.5)
    return y


def kudarc():
    """loccsanás + lefelé csúszó mély hang (a hajó elsüllyed)"""
    t = t_(2.0)
    loccs = alul(rng.standard_normal(len(t)), 1600) * np.exp(-t * 3) * np.minimum(t / 0.03, 1)
    bug = 0
    for k in range(9):
        tt = rng.uniform(0.3, 1.6)
        s = np.clip(t - tt, 0, None)
        bug = bug + (t >= tt) * np.sin(2 * np.pi * (300 + 900 * s) * s) * np.exp(-s * 30) * 0.4
    mely = sum(harmonika(hz(m), 2.0, 900) for m in [38, 41, 44]) * np.exp(-t * 1.2) * 0.3
    return zengetes(loccs + bug + mely, 1.8, 0.3)


def harang():
    """hajóharang: két ütés"""
    t = t_(2.2)
    y = np.zeros_like(t)
    for tt in (0.0, 0.35):
        s = np.clip(t - tt, 0, None)
        for f, a, d in [(784, 1.0, 1.6), (1568, 0.5, 2.5), (2010, 0.35, 3.2), (2637, 0.2, 4.5)]:
            y += (t >= tt) * a * np.sin(2 * np.pi * f * s) * np.exp(-s * d)
    return zengetes(y * 0.6, 1.5, 0.25)


def gyozelem():
    hangok = [(62, 0.18), (66, 0.18), (69, 0.18), (74, 0.36), (69, 0.18), (74, 0.8)]
    x = np.concatenate([harmonika(hz(m), d) for m, d in hangok])
    b = np.concatenate([harmonika(hz(m), d, 800) for m, d in [(38, 0.54), (45, 0.54), (38, 0.8)]])
    n = max(len(x), len(b))
    y = np.zeros(n)
    y[: len(x)] += x
    y[: len(b)] += b * 0.6
    return zengetes(y, 1.5, 0.25)


def vereseg():
    hangok = [(69, 0.35), (67, 0.35), (65, 0.35), (62, 1.0)]
    x = np.concatenate([harmonika(hz(m - 12), d, 1200) for m, d in hangok])
    return zengetes(x, 2.0, 0.35)


def kattint():
    t = t_(0.05)
    return np.sin(2 * np.pi * 1800 * t) * np.exp(-t * 160)


def csengo():
    t = t_(1.2)
    y = np.zeros_like(t)
    for f, tt in [(1318.5, 0.0), (1760.0, 0.13)]:
        s = np.clip(t - tt, 0, None)
        y += (t >= tt) * np.exp(-s * 5) * (np.sin(2 * np.pi * f * s) + 0.3 * np.sin(2 * np.pi * f * 2.76 * s) * np.exp(-s * 9))
    return y


# ── Zene: tengerészdal 6/8-ban, d-moll, harmonikával (saját dallam) ──

def zene():
    utem = 1.8                      # egy 6/8-os ütem (két „hullám”)
    nyolcad = utem / 6
    akkordok = ["Dm", "Dm", "C", "C", "Bb", "C", "Dm", "Dm"] * 3
    hangok = {"Dm": [50, 53, 57], "C": [48, 52, 55], "Bb": [46, 50, 53]}
    alap = {"Dm": 38, "C": 36, "Bb": 34}
    hossz = utem * len(akkordok)
    N = int(SR * hossz)
    y = np.zeros(N + SR * 3)
    for k, ak in enumerate(akkordok):
        i0 = int(SR * k * utem)
        # basszus az 1. és a 4. nyolcadon
        for j, m in [(0, alap[ak]), (3, alap[ak] + 7)]:
            b = harmonika(hz(m), nyolcad * 2.6, 600) * 0.55
            i = i0 + int(SR * j * nyolcad)
            y[i:i + len(b)] += b
        # harmonika-akkord a 2-3. és az 5-6. nyolcadon („um-pa-pa”)
        for j in (1, 2, 4, 5):
            a_ = sum(harmonika(hz(m), nyolcad * 0.85, 1600) for m in hangok[ak]) * 0.16
            i = i0 + int(SR * j * nyolcad)
            y[i:i + len(a_)] += a_
        # csörgő
        for j in range(6):
            t = t_(0.08)
            c = alul(rng.standard_normal(len(t)), 7000) * np.exp(-t * 60) * (0.18 if j % 3 == 0 else 0.08)
            i = i0 + int(SR * j * nyolcad)
            y[i:i + len(c)] += c
    # dallam (nyolcadokban): a második és a harmadik körben szól
    dallam = [(62, 3), (65, 1), (64, 1), (62, 1), (60, 3), (64, 3), (67, 2), (65, 1), (64, 2), (62, 1), (65, 6),
              (62, 2), (62, 1), (69, 3), (67, 2), (65, 1), (64, 3), (60, 3), (62, 2), (64, 1), (65, 2), (64, 1), (62, 6)]
    for kezd in (8 * utem, 16 * utem):
        poz = kezd
        for m, d in dallam:
            mp = d * nyolcad
            h = harmonika(hz(m + 12), mp * 0.95, 2600) * 0.32
            i = int(SR * poz)
            if i + len(h) < len(y):
                y[i:i + len(h)] += h
            poz += mp
    y = zengetes(y, 1.6, 0.22)
    farok = y[N:]
    y = y[:N].copy()
    y[:len(farok)] += farok
    return y


if __name__ == "__main__":
    for nev, f in [("kurt", kurt), ("dob", dob), ("erme", erme), ("agyu", agyu), ("siker", siker),
                   ("kudarc", kudarc), ("harang", harang), ("gyozelem", gyozelem), ("vereseg", vereseg),
                   ("kattint", kattint), ("csengo", csengo)]:
        ment(nev, f(), 0.8)
    ment("zene", zene(), 0.5)
    print("kész:", sorted(os.listdir(KI)))