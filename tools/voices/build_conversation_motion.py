#!/usr/bin/env python3
"""Bake 40 ms speech amplitude samples from the original PCM recordings."""
from array import array
from math import sqrt
from sys import byteorder
import json
import wave
from pathlib import Path

dialogue = Path(__file__).resolve().parents[2] / "assets/audio/dialogue"
envelopes = {}
for path in sorted(dialogue.glob("context_*.wav")):
    with wave.open(str(path), "rb") as recording:
        if recording.getsampwidth() != 2:
            raise ValueError(f"Expected 16-bit PCM in {path.name}")
        window = round(recording.getframerate() * 0.04)
        samples = []
        while chunk := recording.readframes(window):
            pcm = array("h", chunk)
            if byteorder != "little":
                pcm.byteswap()
            samples.append(sqrt(sum(value * value for value in pcm) / len(pcm)))
    if not samples:
        continue
    reference = max(1, sorted(samples)[int(0.85 * (len(samples) - 1))])
    envelopes[path.stem] = [
        round(min(1, max(0, (sample / reference - 0.08) / 0.92)), 2)
        for sample in samples
    ]
(dialogue / "conversation_motion.json").write_text(
    json.dumps(envelopes, separators=(",", ":")) + "\n"
)
print(f"Baked speech motion for {len(envelopes)} recordings")
