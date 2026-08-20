#!/usr/bin/env python3
"""Rebuild sounds/ from the original OpenGameArt sources.

Downloads each upstream file, converts it to 16-bit 44.1 kHz WAV, peak-normalises
to -3 dBFS so no sound is jarringly louder than its neighbours, and writes the
result into sounds/. Run this only when changing the sound set -- the tool itself
never touches the network.

Requires macOS (uses afconvert). Python 3.9+, stdlib only.
"""

import array
import os
import shutil
import subprocess
import sys
import tempfile
import urllib.request
import wave

OGA = "https://opengameart.org/sites/default/files"
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DEST = os.path.join(ROOT, "sounds")

PEAK = 0.708     # -3 dBFS
FADE = 0.008     # seconds, applied to extracted clips only
LEAD_IN = 0.30   # seconds of silence prepended to every sound

# Why LEAD_IN: on Bluetooth output (AirPods and friends) an idle link takes
# 1-2s to wake, and the first fraction of a second of audio is swallowed while
# it ramps up -- which for a bell is precisely the attack. A little silence up
# front means the transient survives. It costs nothing on wired output, where
# the whole sound is late by well under the time it takes to notice.

# name -> (url, trim) where trim is None or (start_s, end_s)
SOURCES = {
    "airfryer":  (f"{OGA}/airfryer01.wav", (120.35, 122.10)),
    "ding":      (f"{OGA}/ding_03.ogg", None),
    "double":    (f"{OGA}/ding_double_01.ogg", None),
    "bell":      (f"{OGA}/100-CC0-SFX_0.zip#bell_01.ogg", None),
    "glassbell": (f"{OGA}/hjm-glass_bell_1.wav", None),
    "complete":  (f"{OGA}/completetask_0.mp3", None),
    "alert":     (f"{OGA}/alert.wav", None),
}


def fetch(url, dest):
    if "#" in url:
        zip_url, member = url.split("#", 1)
        zpath = os.path.join(os.path.dirname(dest), "bundle.zip")
        if not os.path.exists(zpath):
            urllib.request.urlretrieve(zip_url, zpath)
        import zipfile
        with zipfile.ZipFile(zpath) as z:
            name = next(n for n in z.namelist() if os.path.basename(n) == member)
            with z.open(name) as src, open(dest, "wb") as out:
                shutil.copyfileobj(src, out)
    else:
        urllib.request.urlretrieve(url, dest)


def to_pcm16(src, dest):
    subprocess.run(
        ["afconvert", "-f", "WAVE", "-d", "LEI16@44100", src, dest],
        check=True, capture_output=True,
    )


def process(src, dest, trim):
    """Trim (optionally), peak-normalise, and write a 16-bit WAV."""
    with wave.open(src) as w:
        nch, sr, n = w.getnchannels(), w.getframerate(), w.getnframes()
        if trim:
            start, end = trim
            w.setpos(min(int(start * sr), n - 1))
            frames = w.readframes(int((end - start) * sr))
        else:
            frames = w.readframes(n)

    a = array.array("h")
    a.frombytes(frames[: len(frames) // 2 * 2])

    peak = max((abs(v) for v in a), default=0)
    if peak:
        gain = int(32767 * PEAK) / peak
        a = array.array("h", [max(-32768, min(32767, int(v * gain))) for v in a])

    if trim:  # de-click the cut edges
        fade = int(FADE * sr) * nch
        for i in range(0, min(fade, len(a) // 2)):
            scale = i / fade
            a[i] = int(a[i] * scale)
            a[-1 - i] = int(a[-1 - i] * scale)

    if LEAD_IN:
        a = array.array("h", [0] * int(LEAD_IN * sr) * nch) + a

    with wave.open(dest, "wb") as out:
        out.setnchannels(nch)
        out.setsampwidth(2)
        out.setframerate(sr)
        out.writeframes(a.tobytes())

    return len(a) / nch / sr


def main():
    if not shutil.which("afconvert"):
        sys.exit("afconvert not found -- this script requires macOS.")

    os.makedirs(DEST, exist_ok=True)
    with tempfile.TemporaryDirectory() as tmp:
        for name, (url, trim) in SOURCES.items():
            raw = os.path.join(tmp, name + os.path.splitext(url.split("#")[-1])[1])
            pcm = os.path.join(tmp, name + ".pcm.wav")
            out = os.path.join(DEST, name + ".wav")

            print(f"  {name:<10} fetching...", end="", flush=True)
            fetch(url, raw)
            to_pcm16(raw, pcm)
            dur = process(pcm, out, trim)
            print(f"\r  {name:<10} {dur:5.2f}s  {os.path.getsize(out) / 1024:6.0f} KB")

    print(f"\nWrote {len(SOURCES)} sounds to {DEST}")
    print("Remember to keep CREDITS.md in sync.")


if __name__ == "__main__":
    main()
