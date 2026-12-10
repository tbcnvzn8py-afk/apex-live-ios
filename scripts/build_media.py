import json
import shutil
import urllib.request
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
SOURCE = Path('/var/minis/workspace/f1probe')
ASSETS = ROOT / 'ApexLive/Assets.xcassets'
TEAM_ORDER = ['mercedes', 'redbullracing', 'mclaren', 'ferrari', 'racingbulls', 'alpine', 'haas', 'audi', 'williams', 'astonmartin', 'cadillac']
TEAM_BY_NAME = {
    'Mercedes': 'mercedes', 'Red Bull': 'redbullracing', 'McLaren': 'mclaren', 'Ferrari': 'ferrari',
    'RB F1 Team': 'racingbulls', 'Alpine F1 Team': 'alpine', 'Haas F1 Team': 'haas',
    'Audi': 'audi', 'Williams': 'williams', 'Aston Martin': 'astonmartin', 'Cadillac F1 Team': 'cadillac',
}
TEAM_COLORS = {
    'mercedes': '00D7B6', 'redbullracing': '4781D7', 'mclaren': 'F47600', 'ferrari': 'ED1131',
    'racingbulls': '6C98FF', 'alpine': '00A1E8', 'haas': 'BFC3C7', 'audi': 'F2003C',
    'williams': '1868DB', 'astonmartin': '229971', 'cadillac': 'A6A8AB',
}
DRIVER_IDS = {
    'ANT': 'andant01', 'VER': 'maxver01', 'RUS': 'georus01', 'NOR': 'lannor01',
    'HAM': 'lewham01', 'LEC': 'chalec01', 'PIA': 'oscpia01', 'HAD': 'isahad01',
    'LAW': 'lialaw01', 'GAS': 'piegas01', 'LIN': 'arvlin01', 'COL': 'fracol01',
    'BEA': 'olibea01', 'BOR': 'gabbor01', 'HUL': 'nichul01', 'SAI': 'carsai01',
    'OCO': 'estoco01', 'ALO': 'feralo01', 'ALB': 'alealb01', 'TSU': 'yuktsu01',
    'HIR': 'ryohir01', 'STR': 'lanstr01', 'BOT': 'valbot01', 'PER': 'serper01', 'CAM': 'rafcam01',
}
BASE = 'https://media.formula1.com/image/upload/c_lfill,w_440/q_auto/v1740000001/common/f1/2026'

def circular(image):
    image = image.resize((252, 252), Image.Resampling.LANCZOS).convert('RGBA')
    mask = Image.new('L', (252, 252))
    ImageDraw.Draw(mask).ellipse((0, 0, 251, 251), fill=255)
    image.putalpha(mask)
    return image

def driver_icon(source, color, face):
    width, height = source.size
    x, y, w, h = face['bbox']
    fw, fh = w * width, h * height
    fx, fy = x * width, (1 - y - h) * height
    unit = max(fw, fh)
    side = round(unit * 2.8)
    left = round(fx + fw / 2 - side / 2)
    top = round(fy - unit * 0.45)
    right, bottom = left + side, top + side
    crop = Image.new('RGBA', (side, side))
    box = (max(0, left), max(0, top), min(width, right), min(height, bottom))
    part = source.crop(box)
    crop.paste(part, (max(0, -left), max(0, -top)), part)
    canvas = Image.new('RGBA', (side, side), '#' + color)
    canvas.paste(crop, (0, 0), crop)
    return circular(canvas)

def team_icon(source, color):
    canvas = Image.new('RGBA', (252, 252), '#' + color)
    source.thumbnail((166, 166), Image.Resampling.LANCZOS)
    canvas.paste(source, ((252 - source.width) // 2, (252 - source.height) // 2), source)
    return circular(canvas)

def save_imageset(name, image):
    directory = ASSETS / f'{name}.imageset'
    directory.mkdir(parents=True, exist_ok=True)
    contents = {'images': [], 'info': {'author': 'xcode', 'version': 1}}
    for scale, pixels in [(1, 84), (2, 168), (3, 252)]:
        filename = f'{name}{"@" + str(scale) + "x" if scale > 1 else ""}.png'
        image.resize((pixels, pixels), Image.Resampling.LANCZOS).save(directory / filename, optimize=True)
        contents['images'].append({'filename': filename, 'idiom': 'universal', 'scale': f'{scale}x'})
    json.dump(contents, open(directory / 'Contents.json', 'w'), indent=2)

for pattern in ['driver_*.imageset', 'team_*.imageset']:
    for directory in ASSETS.glob(pattern):
        shutil.rmtree(directory)

standings = json.load(open(SOURCE / 'driverstandings.json'))['MRData']['StandingsTable']['StandingsLists'][0]['DriverStandings']
faces = json.load(open(ROOT / 'scripts/face_bounds.json'))
manifest = {'source': 'Formula 1 official media (2026)', 'drivers': [], 'teams': []}
contact = Image.new('RGB', (6 * 180, 7 * 205), '#18191C')
draw = ImageDraw.Draw(contact)

for index, standing in enumerate(standings):
    code = standing['Driver']['code']
    team = TEAM_BY_NAME[standing['Constructors'][0]['name']]
    driver_id = DRIVER_IDS[code]
    url = f'{BASE}/{team}/{driver_id}/2026{team}{driver_id}right.webp'
    path = SOURCE / f'{code}.webp'
    if not path.exists():
        urllib.request.urlretrieve(url, path)
    if path.stat().st_size < 20_000:
        raise RuntimeError(f'Unexpected placeholder: {code}')
    image = Image.open(path).convert('RGBA')
    icon = driver_icon(image, TEAM_COLORS[team], faces[code])
    asset = f'driver_{code}'
    save_imageset(asset, icon)
    manifest['drivers'].append({'code': code, 'team': team, 'asset': asset, 'official_url': url})
    x, y = (index % 6) * 180, (index // 6) * 205
    contact.paste(icon.resize((160, 160)), (x + 10, y))
    draw.text((x + 10, y + 168), f'{index + 1}. {code}', fill='white')

for index, team in enumerate(TEAM_ORDER):
    url = f'{BASE}/{team}/2026{team}logowhite.webp'
    path = SOURCE / f'team_{team}.webp'
    if not path.exists():
        urllib.request.urlretrieve(url, path)
    image = Image.open(path).convert('RGBA')
    icon = team_icon(image, TEAM_COLORS[team])
    asset = f'team_{team}'
    save_imageset(asset, icon)
    manifest['teams'].append({'team': team, 'asset': asset, 'official_url': url})
    slot = index + 25
    x, y = (slot % 6) * 180, (slot // 6) * 205
    contact.paste(icon.resize((160, 160)), (x + 10, y))
    draw.text((x + 10, y + 168), team, fill='white')

json.dump(manifest, open(ROOT / 'scripts/media_manifest.json', 'w'), ensure_ascii=False, indent=2)
contact.save(SOURCE / 'official_final_contact.png')
print(f"Built {len(manifest['drivers'])} official driver and {len(manifest['teams'])} official team image sets")
