"""Bind the 60 real studio_gl.gd output plates into an offline, independent viewer.

    python Forge/album.py /path/to/the/captures /path/to/Atlas-10.0.html

Only opaque, indexed PNG is embedded. Compare every channel after decoding
before writing; no resize, grading or resampling is allowed in this step.
"""
from base64 import b64encode
from io import BytesIO
from pathlib import Path
import argparse
import json
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
GAME = ROOT / 'Ashbell'
FRAMES = [
    ('valley',  'Златолесье',      'Вейра',   '14:30'),
    ('lamps',   'Красная луна',    'Вейра',   '22:09'),
    ('crypt',   'Девять свечей',   'Склеп',   '10:06'),
    ('candle',  'С фонарём',       'Склеп',   '22:30'),
    ('hall',    'Поместье',        'Вейра',   '12:06'),
    ('market',  'Гримвей',         'Равенна', '09:36'),
    ('orange',  'Ночной рынок',    'Равенна', '22:35'),
    ('plaza',   'У ворот',         'Равенна', '11:39'),
    ('road',    'В пшенице',       'Равенна', '11:52'),
    ('country', 'Над дорогой',     'Равенна', '14:20'),
    ('citadel', 'Кернталь',        'Равенна', '12:36'),
    ('dusk',    'Рассвет на мосту','Равенна', '06:21'),
    ('moon',    'Лунная ночь',     'Равенна', '22:30'),
    ('swift',   'Быстрый режим',   'Вейра',   '14:30'),
    ('fine',    'Мелкий пиксель',  'Вейра',   '14:30'),
]


def b64(data):
    return b64encode(data).decode('ascii')


def bind(folder, destination):
    album = []
    seen = set()
    for key, name, location, hour in FRAMES:
        w, h = (576, 324) if key == 'fine' else (384, 216)
        row = dict(name=name, place=location, clock=hour, w=w, h=h, plates=[])
        for j in range(4):
            source = folder / f'{key}{j}.png'
            with Image.open(source) as f:
                assert f.size == (w, h)
                if 'A' in f.getbands():
                    assert f.getchannel('A').getextrema() == (255, 255)
                im = f.convert('RGB')
            inks = im.getcolors()
            assert inks and 12 <= len(inks) <= (80, 112, 48, 48)[j]
            packed = im.convert('P', palette=Image.Palette.ADAPTIVE, colors=len(inks), dither=Image.Dither.NONE)
            buf = BytesIO()
            packed.save(buf, 'PNG', optimize=True)
            with Image.open(BytesIO(buf.getvalue())) as check:
                assert check.convert('RGB').tobytes() == im.tobytes(), source
            data = b64(buf.getvalue())
            assert data not in seen, source
            seen.add(data)
            row['plates'].append(dict(colors=len(inks), data='data:image/png;base64,' + data))
        album.append(row)
    html = Path(__file__).with_name('album.html.in').read_text(encoding='utf-8')
    for name, value in [('album', json.dumps(album, ensure_ascii=False, separators=(',', ':'))),
                        ('sigil', b64((GAME / 'art/sigil.png').read_bytes())),
                        ('pixel', b64((GAME / 'fonts/pixel.ttf').read_bytes())),
                        ('license', (GAME / 'fonts/pixel-license.txt').read_text(encoding='utf-8'))]:
        token = f'@@{name}@@'
        assert html.count(token) == 1
        html = html.replace(token, value)
    assert '@@' not in html
    destination.write_bytes(html.encode('utf-8'))
    print(f'{len(seen)} lossless plates, {destination.stat().st_size} bytes')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('folder', type=Path, help='studio_gl.gd store directory')
    parser.add_argument('output', type=Path, help='HTML destination')
    args = parser.parse_args()
    bind(args.folder, args.output)
