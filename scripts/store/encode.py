"""Convert gameplay masters to small, streamable H.264 and VP9 clips."""
from pathlib import Path
import subprocess
import sys

source = Path(sys.argv[1])
dest = Path(sys.argv[2]) / "video"
dest.mkdir(parents=True, exist_ok=True)
for name in ["trailer-wide", "trailer-tall", "preview-800x470"]:
    short = name.startswith("preview")
    inputs = ["ffmpeg", "-loglevel", "error", "-y", "-i", str(source / (name + ".mp4"))]
    # Chromium captures are full range. Convert the samples and set the
    # matching metadata so mobile decoders and desktop players agree.
    inputs += ["-vf", "scale=in_range=auto:out_range=tv:out_color_matrix=bt709,format=yuv420p",
               "-color_range", "tv", "-colorspace", "bt709", "-color_trc", "bt709",
               "-color_primaries", "bt709"]
    args = ["-an"] if short else ["-c:a", "aac", "-b:a", "128k", "-af", "volume=4dB"]
    subprocess.run(inputs + [
        "-c:v", "libx264", "-threads", "3", "-preset", "medium", "-crf", "18",
        "-maxrate", "2750k" if short else "3500k", "-bufsize", "3600k" if short else "4800k",
        "-profile:v", "high", "-pix_fmt", "yuv420p", "-movflags", "+faststart",
    ] + args + [str(dest / (name + ".mp4"))], check=True)
    if short:
        subprocess.run(inputs + [
            "-an", "-c:v", "libvpx-vp9", "-b:v", "1550k", "-crf", "24", "-row-mt", "1",
            "-threads", "3", "-speed", "3", "-pix_fmt", "yuv420p", str(dest / (name + ".webm")),
        ], check=True)
