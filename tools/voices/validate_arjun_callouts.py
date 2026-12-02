"""Check the complete offline Arjun callout batch before Godot import."""
import argparse
from array import array
import json
import math
import sys
import wave
from pathlib import Path

from generate_errand_voices import ARJUN_CALLOUTS, OUTPUT


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--directory", type=Path, default=OUTPUT)
    args = parser.parse_args()
    failed = False
    for name in ARJUN_CALLOUTS:
        try:
            with wave.open(str(args.directory / f"{name}.wav"), "rb") as clip:
                duration = clip.getnframes() / clip.getframerate()
                if clip.getnchannels() != 1 or clip.getsampwidth() != 2 or not .2 < duration < 12:
                    raise ValueError("expected a short mono PCM16 recording")
                pcm = array("h", clip.readframes(clip.getnframes()))
                if sys.byteorder != "little":
                    pcm.byteswap()
                if not pcm or sum(value * value for value in pcm) < 25 * len(pcm):
                    raise ValueError("recording is silent")
            envelope = json.loads((args.directory / f"{name}_envelope.json").read_text())
            step, weights = envelope["step"], envelope["weights"]
            if not .019 <= step <= .021 or not weights or abs(len(weights) * step - duration) > .022:
                raise ValueError("envelope duration does not match recording")
            if not all(math.isfinite(value) and 0 <= value <= 1 for value in weights) or max(weights) < .2:
                raise ValueError("envelope has invalid or silent weights")
        except (OSError, ValueError, EOFError, wave.Error, KeyError, TypeError) as error:
            print(f"FAIL {name}: {error}")
            failed = True
        else:
            print(f"PASS {name}: {duration:.2f}s")
    return int(failed)


if __name__ == "__main__":
    raise SystemExit(main())
