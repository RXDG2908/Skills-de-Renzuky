"""Gets .wav sound effects ready for a game. Standard library only.

    python sfx_prep.py info  door.wav                     length, loudness, silence, loop click
    python sfx_prep.py trim  door.wav out.wav             cut the silence off both ends
    python sfx_prep.py level door.wav out.wav --peak -3   set the loudest point
    python sfx_prep.py split steps.wav out/               one file per sound in a recording
    python sfx_prep.py loop  wind.wav out.wav             make the end run into the start without a click

Reads 8, 16, 24 and 32-bit PCM .wav files and writes 16-bit. The input file is never changed.
"""
import argparse
import math
import sys
import wave
from array import array
from pathlib import Path


class SfxError(Exception):
    pass


class Sound:
    """frames is a list of channels, each a list of floats from -1 to 1."""

    def __init__(self, rate, channels):
        self.rate = rate
        self.channels = channels

    def __len__(self):
        return len(self.channels[0])

    @property
    def seconds(self):
        return len(self) / self.rate

    def cut(self, start, end):
        return Sound(self.rate, [c[max(0, start):end] for c in self.channels])


def read(path):
    try:
        with wave.open(str(path), "rb") as file:
            width, count, rate = file.getsampwidth(), file.getnchannels(), file.getframerate()
            data = file.readframes(file.getnframes())
    except (wave.Error, EOFError) as error:
        raise SfxError(f"{path} is not a plain PCM .wav file ({error})") from None
    except OSError as error:
        raise SfxError(f"Can't read {path}: {error.strerror}") from None
    if width == 1:  # 8-bit wav is unsigned
        samples = [(b - 128) / 128 for b in data]
    else:
        scale = float(1 << (8 * width - 1))
        samples = [int.from_bytes(data[i:i + width], "little", signed=True) / scale
                   for i in range(0, len(data) - width + 1, width)]
    if len(samples) < count:
        raise SfxError(f"{path} has no sound in it")
    return Sound(rate, [samples[c::count] for c in range(count)])


def write(path, sound):
    out = array("h", bytes(2 * len(sound) * len(sound.channels)))
    for c, channel in enumerate(sound.channels):
        out[c::len(sound.channels)] = array("h", (max(-32768, min(32767, round(s * 32767))) for s in channel))
    if sys.byteorder == "big":
        out.byteswap()
    Path(path).parent.mkdir(parents=True, exist_ok=True)
    with wave.open(str(path), "wb") as file:
        file.setnchannels(len(sound.channels))
        file.setsampwidth(2)
        file.setframerate(sound.rate)
        file.writeframes(out.tobytes())


def decibels(value):
    return 20 * math.log10(value) if value > 0 else -math.inf


def peak(sound):
    return max((abs(s) for c in sound.channels for s in c), default=0.0)


def rms(sound):
    total = sum(s * s for c in sound.channels for s in c)
    return math.sqrt(total / max(1, len(sound) * len(sound.channels)))


def loud_parts(sound, threshold_db=-45.0, gap=0.25):
    """(start, end) frames of every stretch louder than the threshold. Gaps shorter than `gap` seconds are bridged."""
    limit = 10 ** (threshold_db / 20)
    block = max(1, sound.rate // 200)  # 5 ms
    parts = []
    for start in range(0, len(sound), block):
        if any(abs(s) > limit for c in sound.channels for s in c[start:start + block]):
            end = min(len(sound), start + block)
            if parts and start - parts[-1][1] < gap * sound.rate:
                parts[-1][1] = end
            else:
                parts.append([start, end])
    return [tuple(p) for p in parts]


def fade(sound, seconds=0.005):
    """Short fades at both ends, so a cut never clicks."""
    n = min(int(seconds * sound.rate), len(sound) // 2)
    for channel in sound.channels:
        for i in range(n):
            channel[i] *= i / n
            channel[-1 - i] *= i / n
    return sound


def trim(sound, threshold_db=-45.0, keep=0.01):
    parts = loud_parts(sound, threshold_db)
    if not parts:
        raise SfxError("The whole file is quieter than the threshold. Try a lower --threshold.")
    pad = int(keep * sound.rate)
    return fade(sound.cut(parts[0][0] - pad, parts[-1][1] + pad))


def level(sound, peak_db=-3.0):
    current = peak(sound)
    if current == 0:
        raise SfxError("The file is completely silent.")
    gain = 10 ** (peak_db / 20) / current
    return Sound(sound.rate, [[s * gain for s in c] for c in sound.channels])


def split(sound, threshold_db=-45.0, gap=0.25, shortest=0.03, keep=0.01):
    pad = int(keep * sound.rate)
    return [fade(sound.cut(start - pad, end + pad)) for start, end in loud_parts(sound, threshold_db, gap)
            if end - start >= shortest * sound.rate]


def seam(sound):
    """How big the jump is from the last sample back to the first, next to the sound's usual steps. Under 3 is fine."""
    worst = 0.0
    for c in sound.channels:
        steps = [abs(b - a) for a, b in zip(c, c[1:])]
        usual = math.sqrt(sum(s * s for s in steps) / len(steps)) if steps else 0
        worst = max(worst, abs(c[0] - c[-1]) / max(usual, 1e-4))
    return worst


def loop(sound, blend=0.25):
    """Fades the last `blend` seconds into the first, so the result is that much shorter and has no seam."""
    n = int(blend * sound.rate)
    if n < 1 or len(sound) < 3 * n:
        raise SfxError("The sound must be at least 3 times longer than --blend.")
    channels = []
    for c in sound.channels:
        body = c[:len(c) - n]
        for i in range(n):
            angle = (i / n) * math.pi / 2
            body[i] = c[i] * math.sin(angle) + c[len(c) - n + i] * math.cos(angle)
        channels.append(body)
    return Sound(sound.rate, channels)


def info(sound):
    parts = loud_parts(sound)
    lead = parts[0][0] / sound.rate if parts else sound.seconds
    tail = (len(sound) - parts[-1][1]) / sound.rate if parts else 0
    jump = seam(sound)
    return "\n".join([
        f"{sound.seconds:.2f} s, {len(sound.channels)} channel(s), {sound.rate} Hz",
        f"loudest point {decibels(peak(sound)):.1f} dB, average {decibels(rms(sound)):.1f} dB",
        f"silence: {lead:.2f} s at the start, {tail:.2f} s at the end",
        f"separate sounds: {len(parts)}",
        f"loop seam: {jump:.1f} ({'clean' if jump < 3 else 'will click, try: loop'})",
    ])


def main(argv=None):
    parser = argparse.ArgumentParser(description="Get .wav sound effects ready for a game.")
    commands = parser.add_subparsers(dest="command", required=True)
    for name, text in (("info", "describe a file"), ("trim", "cut silence off both ends"),
                       ("level", "set the loudest point"), ("split", "one file per sound"),
                       ("loop", "make a seamless loop")):
        command = commands.add_parser(name, help=text)
        command.add_argument("input", type=Path)
        if name != "info":
            command.add_argument("output", type=Path)
        if name in ("trim", "split"):
            command.add_argument("--threshold", type=float, default=-45.0, metavar="DB", help="quieter than this is silence")
        if name == "level":
            command.add_argument("--peak", type=float, default=-3.0, metavar="DB")
        if name == "split":
            command.add_argument("--gap", type=float, default=0.25, metavar="SECONDS", help="silence between two sounds")
        if name == "loop":
            command.add_argument("--blend", type=float, default=0.25, metavar="SECONDS")
    args = parser.parse_args(argv)
    try:
        if args.command != "info" and args.output.resolve() == args.input.resolve():
            raise SfxError("Give a different output name, so your original stays safe.")
        sound = read(args.input)
        if args.command == "info":
            print(info(sound))
        elif args.command == "split":
            takes = split(sound, args.threshold, args.gap)
            for i, take in enumerate(takes, 1):
                path = args.output / f"{args.input.stem}_{i:02}.wav"
                write(path, take)
                print(f"{path}  {take.seconds:.2f} s")
            print(f"{len(takes)} sound(s)")
        else:
            if args.command == "trim":
                result = trim(sound, args.threshold)
            elif args.command == "level":
                result = level(sound, args.peak)
            else:
                result = loop(sound, args.blend)
            write(args.output, result)
            print(f"{args.output}  {sound.seconds:.2f} s -> {result.seconds:.2f} s")
    except SfxError as error:
        print(f"Error: {error}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
