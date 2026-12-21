"""Assemble the upload and catalog files, verifying the two ZIPs independently.
Run in the repository root, passing the output of brand.py and encode.py.
"""
from pathlib import Path
from hashlib import sha256
from shutil import copyfile
from zipfile import ZipFile, ZIP_DEFLATED
import json
import re
import struct
import subprocess
import sys

out = Path(sys.argv[1])
out.mkdir(parents=True, exist_ok=True)
version = json.loads(Path('package.json').read_text())['version'].removesuffix('.0')
prefix = 'chaika-v' + version
game = prefix + '-yandex.zip'
offline = prefix + '.html'
files = []


def add(name, source=None):
    target = out / name
    target.parent.mkdir(parents=True, exist_ok=True)
    if source:
        copyfile(source, target)
    if not target.is_file() or not target.stat().st_size:
        raise RuntimeError(f'Missing file: {target}')
    assert name not in files
    files.append(name)
    return target


def png(name, size, source=None):
    file = add(name, source)
    with file.open('rb') as f:
        assert f.read(8) == b'\x89PNG\r\n\x1a\n'
        f.seek(16)
        assert struct.unpack('>II', f.read(8)) == size, file


def trailer(name, size, seconds, codec='h264', sound=True):
    path = add('video/' + name)
    probe = json.loads(subprocess.check_output([
        'ffprobe', '-v', 'error', '-show_streams', '-show_format', '-of', 'json', str(path)
    ]))
    video = probe['streams'][0]
    assert (video['width'], video['height']) == size and video['codec_name'] == codec
    assert video['pix_fmt'] == 'yuv420p' and video['avg_frame_rate'] == '30/1'
    assert abs(float(probe['format']['duration']) - seconds) < 0.1
    assert [s['codec_name'] for s in probe['streams'][1:]] == (['aac'] if sound else [])
    assert path.stat().st_size < (10_000_000 if sound else 5_000_000)
    subprocess.run(['ffmpeg', '-xerror', '-v', 'error', '-i', str(path), '-f', 'null', '-'], check=True)
    print(name, round(path.stat().st_size / 1e6, 2), 'MB')


with ZipFile('dist/chaika-yandex.zip') as archive:
    assert archive.testzip() is None
    names = archive.namelist()
    assert len(names) == len(set(names))
    assert set(['index.html', 'gull/main.js', 'gull/style.css', 'gull/lib/phaser.min.js']) <= set(names)
    assert archive.read('index.html').count(b'src="/sdk.js"') == 1
    for name in names:
        assert re.fullmatch(r'index\.html|gull/(?:main\.js|style\.css|art/[\w-]+\.webp|lib/[\w.-]+\.(?:txt|woff2|js))', name), name
        assert archive.read(name) == Path('dist/yandex', name).read_bytes()
    for item in [b'startShot', b'replayFrame', b'simulateFlight', b'flyCourse', b'localhost']:
        assert item not in archive.read('gull/main.js')
    print(len(names), 'files in game ZIP, uncompressed', sum(f.file_size for f in archive.infolist()))

add('START-HERE.txt', 'publication/START-HERE.txt')
add(game, 'dist/chaika-yandex.zip')
add('CHECKLIST.md', 'publication/CHECKLIST.md')
add('card/ru.txt', 'publication/ru.txt')
add('card/en.txt', 'publication/en.txt')
png('card/icon-512.png', (512, 512))
png('card/cover-800x470.png', (800, 470))
png('card/cover-no-text-800x470.png', (800, 470))
scenes = ['reef', 'pirates', 'ice', 'moon', 'sakura']
for screen, mode, size, frames in [
    ('desktop', 'wide', (1920, 1080), [87, 26, 81, 64, 56]),
    ('mobile', 'tall', (1080, 1920), [87, 81, 81, 59, 56]),
]:
    for i, scene in enumerate(scenes):
        png(f'screenshots/{screen}/0{i+1}-{scene}.png', size,
            f'dist/capture/hd/{mode}-{i}-{frames[i]}.png')
trailer('trailer-wide.mp4', (1280, 720), 20.67)
trailer('trailer-tall.mp4', (720, 1280), 20.67)
trailer('preview-800x470.mp4', (800, 470), 8.27, sound=False)
trailer('preview-800x470.webm', (800, 470), 8.27, 'vp9', sound=False)
add('offline/' + offline, 'dist/chaika.html')

hashes = {name: sha256((out / name).read_bytes()).hexdigest() for name in files}
manifest = ''.join(f'{digest}  {name}\n' for name, digest in hashes.items())
(out / 'SHA256SUMS.txt').write_text(manifest, encoding='utf-8')
add('SHA256SUMS.txt')
bundle = out.parent / (prefix + '-release.zip')
with ZipFile(bundle, 'w', compression=ZIP_DEFLATED, compresslevel=6) as z:
    for name in files:
        z.write(out / name, name)
with ZipFile(bundle) as z:
    assert z.testzip() is None and z.namelist() == files
    for name, digest in hashes.items():
        assert sha256(z.read(name)).hexdigest() == digest
    assert z.read(game) == Path('dist/chaika-yandex.zip').read_bytes()
copyfile(out / game, out.parent / game)
copyfile(out / 'offline' / offline, out.parent / offline)
print('Verified', len(files), 'files in release', bundle, bundle.stat().st_size)
print('Upload', game, hashes[game])
