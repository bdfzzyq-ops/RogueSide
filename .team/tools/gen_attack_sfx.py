# -*- coding: utf-8 -*-
"""D-332：为每把武器生成独有的攻击音效（程序合成，可复现）。

规格（Design/18 §3）：44100 Hz / 单声道 / PCM 16-bit / ≤ 0.6 s / 无静音头 / 峰值 ≤ −3 dBFS / 不循环。
输出：assets/audio/sfx/<key>.wav（只新增文件，不改旧文件）
"""
import os
import wave

import numpy as np

SR = 44100
ROOT = r"D:\Project\Game\assets\audio\sfx"


def n_samples(d):
    return int(round(SR * d))


def tt(d):
    return np.arange(n_samples(d), dtype=np.float64) / SR


def rng_noise(d, seed):
    return np.random.default_rng(seed).standard_normal(n_samples(d))


def env_exp(d, tau, power=1.0):
    return np.exp(-np.power(tt(d) / max(tau, 1e-4), power))


def sweep(d, f0, f1, curve=1.0):
    x = tt(d) / d
    return f0 * np.power(f1 / f0, np.power(x, curve))


def osc(freq, kind="square"):
    ph = 2.0 * np.pi * np.cumsum(freq) / SR
    if kind == "square":
        return np.sign(np.sin(ph))
    if kind == "saw":
        return 2.0 * ((np.cumsum(freq) / SR) % 1.0) - 1.0
    if kind == "tri":
        return 2.0 * np.abs(2.0 * ((np.cumsum(freq) / SR) % 1.0) - 1.0) - 1.0
    return np.sin(ph)


def lp(x, k):
    """简单滑动平均低通；k = 窗口采样数。"""
    k = max(1, int(k))
    if k <= 1 or x.size <= k:
        return x
    c = np.cumsum(np.concatenate(([0.0], np.asarray(x, dtype=np.float64))))
    y = (c[k:] - c[:-k]) / k
    return np.concatenate([np.full(k - 1, x[0]), y])[: x.size]


def hp(x, k):
    return x - lp(x, k)


def hum(freq, d, vib_hz=0.0, vib_depth=0.0):
    f = np.full(n_samples(d), float(freq))
    if vib_hz > 0.0:
        f = f * (1.0 + vib_depth * np.sin(2.0 * np.pi * vib_hz * tt(d)))
    return f


def finish(x, d, peak=0.66, fade_in_ms=1.0, fade_out_ms=6.0):
    """对齐长度到 d、淡入淡出、归一化峰值。"""
    n = n_samples(d)
    out = np.zeros(n)
    m = min(n, x.size)
    out[:m] = x[:m]
    fi = max(1, int(SR * fade_in_ms / 1000.0))
    fo = max(1, int(SR * fade_out_ms / 1000.0))
    out[:fi] *= np.linspace(0.0, 1.0, fi)
    out[-fo:] *= np.linspace(1.0, 0.0, fo)
    peak_now = float(np.max(np.abs(out)))
    if peak_now > 1e-6:
        out *= peak / peak_now
    return out


def save(key, x):
    x = np.clip(x, -1.0, 1.0)
    pcm = (x * 32767.0).astype("<i2")
    path = os.path.join(ROOT, key + ".wav")
    with wave.open(path, "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(SR)
        f.writeframes(pcm.tobytes())
    return path


# ─────────────────────────── 枪械 ───────────────────────────
def s_smg():
    d = 0.10
    body = osc(sweep(d, 1500, 650), "square") * env_exp(d, 0.028)
    click = hp(rng_noise(d, 1), 3) * env_exp(d, 0.006)
    return finish(0.55 * body + 0.30 * click, d)


def s_shotgun():
    d = 0.32
    thump = osc(sweep(d, 150, 55), "sine") * env_exp(d, 0.10)
    blast = lp(rng_noise(d, 2), 18) * env_exp(d, 0.045) * 0.9
    crack = hp(rng_noise(d, 3), 2) * env_exp(d, 0.012) * 0.5
    tail = osc(sweep(d, 340, 90), "saw") * env_exp(d, 0.16) * 0.25
    return finish(0.75 * thump + 0.55 * blast + 0.45 * crack + 0.25 * tail, d)


def s_rifle():
    d = 0.22
    body = osc(sweep(d, 850, 240), "square") * env_exp(d, 0.055)
    crack = hp(rng_noise(d, 4), 4) * env_exp(d, 0.010)
    tail = osc(sweep(d, 420, 170), "sine") * env_exp(d, 0.12) * 0.35
    return finish(0.60 * body + 0.40 * crack + 0.35 * tail, d)


def s_sniper():
    d = 0.36
    snap = hp(rng_noise(d, 5), 2) * env_exp(d, 0.008) * 0.9
    whine = osc(sweep(d, 2600, 420, 0.6), "sine") * env_exp(d, 0.20) * 0.45
    body = osc(sweep(d, 1100, 300), "square") * env_exp(d, 0.05) * 0.5
    return finish(0.80 * snap + 0.55 * whine + 0.45 * body, d)


def s_laser():
    d = 0.28
    f = sweep(d, 2300, 240) * (1.0 + 0.10 * np.sin(2.0 * np.pi * 38.0 * tt(d)))
    zap = osc(f, "sine") * env_exp(d, 0.14)
    spark = hp(rng_noise(d, 6), 5) * env_exp(d, 0.02) * 0.25
    return finish(0.85 * zap + 0.25 * spark, d)


# ─────────────────────────── 法术 ───────────────────────────
def s_staff():
    d = 0.30
    f = hum(0, 0, 9.0, 0.22)
    base = 560.0 * (1.0 + 0.35 * np.sin(2.0 * np.pi * 9.0 * tt(d)))
    tone = osc(base, "sine") * env_exp(d, 0.16)
    tone2 = osc(base * 2.01, "tri") * env_exp(d, 0.10) * 0.35
    air = lp(rng_noise(d, 7), 10) * env_exp(d, 0.10) * 0.20
    return finish(0.85 * tone + 0.30 * tone2 + 0.25 * air, d)


def s_arcane_launcher():
    d = 0.26
    a = osc(hum(720, d), "sine") * env_exp(d, 0.13)
    b = osc(hum(1080, d), "sine") * env_exp(d, 0.09) * 0.55
    shine = osc(hum(1620, d), "sine") * env_exp(d, 0.05) * 0.25
    return finish(0.80 * a + 0.50 * b + 0.25 * shine, d)


def s_arcane_gauntlet():
    d = 0.32
    a = osc(hum(520, d), "sine") * env_exp(d, 0.17)
    b = osc(hum(780, d), "sine") * env_exp(d, 0.13) * 0.6
    c = osc(hum(1170, d), "sine") * env_exp(d, 0.07) * 0.3
    thump = osc(sweep(d, 240, 120), "sine") * env_exp(d, 0.05) * 0.35
    return finish(0.75 * a + 0.55 * b + 0.28 * c + 0.30 * thump, d)


def s_wooden_staff():
    d = 0.24
    knock = osc(sweep(d, 420, 170), "sine") * env_exp(d, 0.045)
    body = lp(rng_noise(d, 8), 8) * env_exp(d, 0.055) * 0.55
    air = lp(rng_noise(d, 9), 26) * env_exp(d, 0.10) * 0.30
    return finish(0.70 * knock + 0.50 * body + 0.30 * air, d)


def s_gem_staff():
    d = 0.34
    a = osc(hum(1320, d), "sine") * env_exp(d, 0.12)
    b = osc(hum(1980, d), "sine") * env_exp(d, 0.09) * 0.6
    c = osc(hum(2640, d), "sine") * env_exp(d, 0.05) * 0.3
    tick = hp(rng_noise(d, 10), 2) * env_exp(d, 0.006) * 0.35
    return finish(0.75 * a + 0.50 * b + 0.28 * c + 0.35 * tick, d)


def s_mummy_staff():
    d = 0.30
    whoosh = lp(rng_noise(d, 11), 30) * np.minimum(1.0, tt(d) / 0.02) * env_exp(d, 0.10)
    hum_low = osc(sweep(d, 260, 180), "sine") * env_exp(d, 0.14) * 0.35
    flutter = lp(rng_noise(d, 12), 8) * env_exp(d, 0.18) * 0.18
    return finish(0.75 * whoosh + 0.35 * hum_low + 0.25 * flutter, d)


def s_viscera_launcher():
    d = 0.28
    f = sweep(d, 190, 62) * (1.0 + 0.14 * np.sin(2.0 * np.pi * 13.0 * tt(d)))
    squelch = osc(f, "saw") * env_exp(d, 0.10)
    wet = lp(rng_noise(d, 13), 20) * env_exp(d, 0.06) * 0.55
    pop = osc(sweep(d, 320, 90), "sine") * env_exp(d, 0.02) * 0.6
    return finish(0.70 * squelch + 0.55 * wet + 0.45 * pop, d)


# ─────────────────────────── 弓 ───────────────────────────
def s_bow():
    d = 0.24
    pluck = osc(sweep(d, 430, 170), "tri") * env_exp(d, 0.055)
    twang = osc(sweep(d, 900, 480), "sine") * env_exp(d, 0.03) * 0.40
    air = hp(rng_noise(d, 14), 6) * env_exp(d, 0.09) * 0.35
    return finish(0.70 * pluck + 0.40 * twang + 0.35 * air, d)


def s_goblin_bow():
    d = 0.24
    pluck = osc(sweep(d, 300, 110), "saw") * env_exp(d, 0.05)
    creak = lp(rng_noise(d, 15), 6) * env_exp(d, 0.07) * 0.45
    air = lp(rng_noise(d, 16), 18) * env_exp(d, 0.10) * 0.30
    return finish(0.65 * pluck + 0.45 * creak + 0.30 * air, d)


# ─────────────────────────── 近战 ───────────────────────────
def s_katana():
    d = 0.16
    slash = hp(rng_noise(d, 21), 2) * env_exp(d, 0.035)
    ring = osc(sweep(d, 3400, 1500), "sine") * env_exp(d, 0.055) * 0.50
    return finish(0.80 * slash + 0.50 * ring, d)


def s_sword():
    d = 0.20
    slash = hp(rng_noise(d, 22), 3) * env_exp(d, 0.045)
    ring = osc(sweep(d, 2400, 900), "sine") * env_exp(d, 0.07) * 0.55
    thump = osc(sweep(d, 220, 110), "sine") * env_exp(d, 0.04) * 0.25
    return finish(0.75 * slash + 0.55 * ring + 0.25 * thump, d)


def s_dagger():
    d = 0.12
    slash = hp(rng_noise(d, 23), 1) * env_exp(d, 0.020)
    ring = osc(sweep(d, 4200, 2400), "sine") * env_exp(d, 0.035) * 0.45
    return finish(0.85 * slash + 0.45 * ring, d)


def s_rapier():
    d = 0.15
    whistle = osc(sweep(d, 3100, 1500), "sine") * env_exp(d, 0.06)
    slash = hp(rng_noise(d, 24), 4) * env_exp(d, 0.03) * 0.35
    return finish(0.85 * whistle + 0.35 * slash, d)


def s_spear():
    d = 0.20
    whoosh = hp(rng_noise(d, 25), 7) * np.minimum(1.0, tt(d) / 0.015) * env_exp(d, 0.055)
    thud = osc(sweep(d, 160, 80), "sine") * env_exp(d, 0.05) * 0.55
    click = hp(rng_noise(d, 26), 2) * env_exp(d, 0.006) * 0.30
    return finish(0.65 * whoosh + 0.55 * thud + 0.30 * click, d)


def s_training_wood():
    d = 0.14
    thwack = osc(sweep(d, 440, 200), "sine") * env_exp(d, 0.04)
    puff = lp(rng_noise(d, 27), 8) * env_exp(d, 0.03) * 0.40
    return finish(0.85 * thwack + 0.40 * puff, d)


def s_goblin_short_sword():
    d = 0.16
    slash = hp(rng_noise(d, 28), 3) * env_exp(d, 0.035)
    ring = osc(sweep(d, 2500, 900), "saw") * env_exp(d, 0.05) * 0.40
    return finish(0.80 * slash + 0.40 * ring, d)


def s_goblin_spear():
    d = 0.20
    whoosh = lp(rng_noise(d, 29), 10) * env_exp(d, 0.06)
    thud = osc(sweep(d, 200, 95), "saw") * env_exp(d, 0.045) * 0.50
    return finish(0.75 * whoosh + 0.50 * thud, d)


def s_mummy_limb():
    d = 0.18
    bone = osc(sweep(d, 260, 95), "sine") * env_exp(d, 0.055)
    crack = hp(rng_noise(d, 30), 2) * env_exp(d, 0.010) * 0.45
    rattle = lp(rng_noise(d, 31), 5) * env_exp(d, 0.09) * 0.25
    return finish(0.80 * bone + 0.45 * crack + 0.25 * rattle, d)


SOUNDS = {
    "fire_smg": s_smg,
    "fire_shotgun": s_shotgun,
    "fire_rifle": s_rifle,
    "fire_sniper": s_sniper,
    "fire_laser": s_laser,
    "fire_staff": s_staff,
    "fire_arcane_launcher": s_arcane_launcher,
    "fire_arcane_gauntlet": s_arcane_gauntlet,
    "fire_wooden_staff": s_wooden_staff,
    "fire_gem_staff": s_gem_staff,
    "fire_mummy_staff": s_mummy_staff,
    "fire_viscera_launcher": s_viscera_launcher,
    "fire_bow": s_bow,
    "fire_goblin_bow": s_goblin_bow,
    "melee_katana": s_katana,
    "melee_sword": s_sword,
    "melee_dagger": s_dagger,
    "melee_rapier": s_rapier,
    "melee_spear": s_spear,
    "melee_training_wood": s_training_wood,
    "melee_goblin_short_sword": s_goblin_short_sword,
    "melee_goblin_spear": s_goblin_spear,
    "melee_mummy_limb": s_mummy_limb,
}

if __name__ == "__main__":
    os.makedirs(ROOT, exist_ok=True)
    for key, fn in SOUNDS.items():
        x = fn()
        path = save(key, x)
        dur = x.size / SR
        peak = float(np.max(np.abs(x)))
        head = float(np.sqrt(np.mean(x[:int(SR * 0.005)] ** 2)))
        print("%-26s %.3fs peak=%.2f(-%.1fdB) headRMS=%.3f %s" % (
            key, dur, peak, -20.0 * np.log10(max(peak, 1e-9)), head, os.path.basename(path)))
