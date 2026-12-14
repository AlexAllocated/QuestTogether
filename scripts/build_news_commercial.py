"""Build the in-game picture and synchronized audio from the approved commercial."""
import argparse
from pathlib import Path
import subprocess
from tempfile import TemporaryDirectory

from build_commercial_controls import encode_soundtrack
from build_commercial_film import build, ROOT


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("video", type=Path)
    parser.add_argument("--audio-master", type=Path, help="Use the original lossless mix for this cut")
    parser.add_argument("--dub-masters", type=Path, help="Regional lossless masters to rebuild with this cut")
    args = parser.parse_args()
    build(args.video, ROOT)
    with TemporaryDirectory() as work:
        master = args.audio_master
        if master is None:
            master = Path(work) / "master.wav"
            subprocess.run(["ffmpeg", "-nostdin", "-v", "error", "-i", str(args.video), "-vn",
                            "-ar", "48000", "-c:a", "pcm_s24le", str(master)], check=True)
        encode_soundtrack(master, args.dub_masters)
