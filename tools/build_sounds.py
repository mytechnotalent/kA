#!/usr/bin/env python3
# MIT License
#
# Copyright (c) 2026 Kevin Thomas
#
# Permission is hereby granted, free of charge, to any person obtaining a copy
# of this software and associated documentation files (the "Software"), to deal
# in the Software without restriction, including without limitation the rights
# to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
# copies of the Software, and to permit persons to whom the Software is
# furnished to do so, subject to the following conditions:
#
# The above copyright notice and this permission notice shall be included in all
# copies or substantial portions of the Software.
#
# THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
# IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
# FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
# AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
# LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
# OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
# SOFTWARE.
#
# Author:  Kevin Thomas
# Email:   kevin@mytechnotalent.com
# GitHub:  https://github.com/mytechnotalent
# File:    build_sounds.py
# Desc:    Fetch and convert the sound effects.
# Created: 2026
"""Fetch the game's sound effects from Mixkit and write them as .wav files.

Each effect is a real, recorded clip from Mixkit (https://mixkit.co), whose
free license lets you use the sounds in commercial and non-commercial projects
with no attribution; they may not be resold or redistributed on a stand-alone
basis, but bundled inside this game they are fine. The clips are downloaded as
MP3, normalised and trimmed with ffmpeg, and written as 16-bit mono WAV into
``assets/sounds`` so raylib (which is built here without MP3 support) can load
them. The footstep source is a loop, so a single step is cut out of it.

Needs ffmpeg on the PATH. Run it with the system Python, isolated::

    python3 -I tools/build_sounds.py

It overwrites the .wav files in ``assets/sounds`` of the engine folder.
"""

from __future__ import annotations

import struct
import subprocess
import wave
from pathlib import Path
from urllib.request import Request, urlopen

# ---------------------------------------------------------------------------
# Sources and format
# ---------------------------------------------------------------------------

#: Where the sound files are written.
OUT_DIR: Path = Path(__file__).resolve().parent.parent / "assets" / "sounds"
#: A temporary folder for the downloaded MP3s and the full footstep loop.
TMP_DIR: Path = OUT_DIR / "_src"
#: The sample rate every effect is written at, in hertz.
RATE: int = 44100
#: A browser-like agent, since Mixkit serves its assets to normal clients.
AGENT: str = "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) Safari/605.1.15"
#: How long a single extracted footstep lasts, in seconds.
STEP_LEN: float = 0.35
#: The Mixkit id of the stones-footstep loop a single step is cut from.
STEP_ID: int = 1270

#: Each effect: its Mixkit sound id, the seconds to keep (None for all) and the
#: target loudness in LUFS. The names match the files sfx.c loads.
SOUNDS: dict[str, tuple[int, float | None, int]] = {
    "shotgun": (1666, None, -15),
    "explosion": (1687, 2.2, -14),
    "door": (1523, 1.8, -16),
    "pickup": (2066, 1.4, -16),
    "win": (2059, 2.6, -15),
    "locked": (948, 1.2, -16),
}


def mixkit_url(sound_id: int) -> str:
    """Return the preview-MP3 URL for a Mixkit sound id.

    Args:
        sound_id: The numeric id of the sound on Mixkit.

    Returns:
        The full URL of that sound's MP3.
    """
    return f"https://assets.mixkit.co/active_storage/sfx/{sound_id}/{sound_id}-preview.mp3"


def download(sound_id: int, dest: Path) -> None:
    """Download one Mixkit MP3 to a file.

    Args:
        sound_id: The numeric id of the sound on Mixkit.
        dest: The path to write the MP3 to.

    Returns:
        None.
    """
    request = Request(mixkit_url(sound_id), headers={"User-Agent": AGENT})
    with urlopen(request, timeout=60) as response:  # noqa: S310 (trusted host)
        dest.write_bytes(response.read())


def ffmpeg(args: list[str]) -> None:
    """Run ffmpeg with the given arguments, quietly, raising on failure.

    Args:
        args: The ffmpeg arguments after the program name.

    Returns:
        None.
    """
    subprocess.run(["ffmpeg", "-y", *args], check=True, capture_output=True)


def to_wav(src: Path, dest: Path, seconds: float | None, lufs: int) -> None:
    """Convert an MP3 to a normalised, trimmed, 16-bit mono WAV.

    Args:
        src: The source MP3 path.
        dest: The WAV path to write.
        seconds: Seconds to keep from the start, or None for the whole clip.
        lufs: The target integrated loudness, in LUFS.

    Returns:
        None.
    """
    trim = ["-t", str(seconds)] if seconds is not None else []
    norm = f"loudnorm=I={lufs}:TP=-1.5"
    ffmpeg(["-i", str(src), *trim, "-ac", "1", "-ar", str(RATE), "-af", norm, "-c:a", "pcm_s16le", str(dest)])


def read_samples(path: Path) -> tuple[list[int], int]:
    """Read every sample of a mono 16-bit WAV.

    Args:
        path: The WAV file to read.

    Returns:
        The samples as signed ints, and the sample rate.
    """
    with wave.open(str(path), "rb") as wav:
        frames = wav.getnframes()
        data = list(struct.unpack(f"<{frames}h", wav.readframes(frames)))
        return data, wav.getframerate()


def loudest_offset(data: list[int], window: int) -> int:
    """Find where the loudest window of samples begins.

    Args:
        data: The samples to scan.
        window: The window length, in samples.

    Returns:
        The start index of the loudest window.
    """
    best = 0
    best_at = 0
    for i in range(0, len(data) - window, int(0.01 * RATE)):
        energy = sum(abs(data[j]) for j in range(i, i + window, 16))
        if energy > best:
            best = energy
            best_at = i
    return best_at


def write_samples(path: Path, data: list[int]) -> None:
    """Write samples as a mono 16-bit WAV.

    Args:
        path: The WAV path to write.
        data: The samples to write.

    Returns:
        None.
    """
    with wave.open(str(path), "wb") as wav:
        wav.setnchannels(1)
        wav.setsampwidth(2)
        wav.setframerate(RATE)
        wav.writeframes(struct.pack(f"<{len(data)}h", *data))


def build_step(src: Path) -> None:
    """Cut a single footstep out of the stones-footstep loop.

    Args:
        src: The MP3 of the footstep loop.

    Returns:
        None.
    """
    full = TMP_DIR / "step_full.wav"
    ffmpeg(["-i", str(src), "-ac", "1", "-ar", str(RATE), "-c:a", "pcm_s16le", str(full)])
    data, rate = read_samples(full)
    window = int(STEP_LEN * rate)
    start = max(0, loudest_offset(data, window) - int(0.03 * rate))
    write_samples(OUT_DIR / "step.wav", data[start : start + window])


def fetch(name: str, sound_id: int) -> Path:
    """Download one sound into the temporary folder.

    Args:
        name: What to call it.
        sound_id: The numeric id of the sound on Mixkit.

    Returns:
        The path of the MP3.
    """
    mp3 = TMP_DIR / f"{name}.mp3"
    download(sound_id, mp3)
    return mp3


def build() -> None:
    """Download, convert and write every sound effect.

    Returns:
        None.
    """
    TMP_DIR.mkdir(parents=True, exist_ok=True)
    for name, (sound_id, seconds, lufs) in SOUNDS.items():
        to_wav(fetch(name, sound_id), OUT_DIR / f"{name}.wav", seconds, lufs)
    build_step(fetch("step", STEP_ID))
    print(f"wrote {len(SOUNDS) + 1} sounds to {OUT_DIR}")


if __name__ == "__main__":
    build()
