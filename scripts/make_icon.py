from PIL import Image, ImageDraw, ImageFont
from pathlib import Path

SIZE = 1024
out = Path(__file__).resolve().parents[1] / "ApexLive/Assets.xcassets/AppIcon.appiconset/AppIcon.png"
im = Image.new("RGB", (SIZE, SIZE), "#08090B")
d = ImageDraw.Draw(im)

# Subtle asphalt bands, clipped by iOS into the system icon shape.
for i in range(-500, 1300, 150):
    d.polygon([(i, 0), (i + 90, 0), (i - 500, 1024), (i - 590, 1024)], fill="#101318")

# A single red racing line turns through the apex.
d.line([(70, 890), (370, 850), (610, 690), (700, 510), (670, 330), (520, 120)], fill="#541624", width=112, joint="curve")
d.line([(70, 890), (370, 850), (610, 690), (700, 510), (670, 330), (520, 120)], fill="#FF304A", width=54, joint="curve")
d.ellipse((628, 454, 756, 582), fill="#08090B")
d.ellipse((654, 480, 730, 556), fill="#FF304A")

font_paths = [
    "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",
    "/usr/share/fonts/dejavu/DejaVuSans-Bold.ttf",
    "/System/Library/Fonts/Supplemental/Arial Bold.ttf",
]
font_path = next((p for p in font_paths if Path(p).exists()), None)
font = ImageFont.truetype(font_path, 176) if font_path else ImageFont.load_default()
small = ImageFont.truetype(font_path, 55) if font_path else ImageFont.load_default()

d.text((86, 165), "APEX", font=font, fill="#F5F7FA", stroke_width=0)
d.rounded_rectangle((92, 385, 308, 466), radius=20, fill="#F5F7FA")
d.text((125, 391), "LIVE", font=small, fill="#08090B")
d.text((93, 520), "01", font=font, fill="#F5F7FA")
out.parent.mkdir(parents=True, exist_ok=True)
im.save(out, "PNG", optimize=True)
print(out)
