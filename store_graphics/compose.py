import math
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

FONTS = Path(sys.argv[1])
SHOTS = Path(sys.argv[2])
OUT = Path(sys.argv[3])
ICON = Path(sys.argv[4])

INK = (15, 17, 20)
SKY = (0, 208, 255)
LIME = (183, 255, 0)
SUNNY = (255, 194, 26)
HOT = (255, 9, 92)
GRAPE = (140, 107, 255)

FLAG = SHOTS / "flag-of-sri-lanka.png"

SCREENS = [
    ("home", "Find the lowest\nprice, instantly", "One search across 49 Sri Lankan stores"),
    ("results", "Every store's price,\nside by side", "The lowest deal is always on top"),
    ("radar", "Mila checks 49\nstores for you", "Live prices in seconds"),
    ("tip", "Type the exact name,\nget the exact deal", "Simple tips for accurate results"),
    ("home-sinhala", "Speaks your\nlanguage", "English, Sinhala and Tamil"),
]


def font(name, size):
    return ImageFont.truetype(str(FONTS / f"GeneralSans-{name}.ttf"), size)


def gradient(size):
    width, height = size
    top, middle, bottom = (255, 255, 255), (178, 240, 255), (40, 214, 255)
    image = Image.new("RGB", size)
    pixels = image.load()
    for y in range(height):
        t = y / (height - 1)
        if t < 0.5:
            a, b, k = top, middle, t / 0.5
        else:
            a, b, k = middle, bottom, (t - 0.5) / 0.5
        row = tuple(round(a[i] + (b[i] - a[i]) * k) for i in range(3))
        for x in range(width):
            pixels[x, y] = row
    return image.convert("RGBA")


def starburst(center, radius, points=14, ratio=0.78):
    cx, cy = center
    shape = []
    for step in range(points * 2):
        angle = math.pi * step / points - math.pi / 2
        r = radius if step % 2 == 0 else radius * ratio
        shape.append((cx + r * math.cos(angle), cy + r * math.sin(angle)))
    return shape


def decorate(canvas, scale):
    layer = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)
    width, height = canvas.size
    draw.polygon(starburst((width * 0.12, height * 0.42), 300 * scale), fill=LIME + (90,))
    draw.polygon(starburst((width * 0.9, height * 0.3), 260 * scale), fill=LIME + (90,))
    for x, y, r, color in [
        (0.05, 0.025, 22, SUNNY), (0.95, 0.03, 16, HOT), (0.95, 0.2, 14, GRAPE),
        (0.05, 0.27, 16, HOT), (0.95, 0.55, 22, SUNNY), (0.04, 0.68, 18, GRAPE),
    ]:
        cx, cy, rr = width * x, height * y, r * scale
        draw.ellipse((cx - rr - 5 * scale, cy - rr - 5 * scale, cx + rr + 5 * scale, cy + rr + 5 * scale), fill=(255, 255, 255, 255))
        draw.ellipse((cx - rr, cy - rr, cx + rr, cy + rr), fill=color + (255,))
    canvas.alpha_composite(layer)


def rounded_mask(size, radius):
    mask = Image.new("L", size, 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, size[0] - 1, size[1] - 1), radius=radius, fill=255)
    return mask


def phone(shot, width):
    bezel = round(width * 0.022)
    screen_width = width - bezel * 2
    screen = shot.resize((screen_width, round(shot.height * screen_width / shot.width)), Image.LANCZOS)
    radius = round(screen_width * 0.135)
    frame = Image.new("RGBA", (width, screen.height + bezel * 2), (0, 0, 0, 0))
    ImageDraw.Draw(frame).rounded_rectangle((0, 0, frame.width - 1, frame.height - 1), radius=radius + bezel, fill=INK + (255,))
    frame.paste(screen, (bezel, bezel), rounded_mask(screen.size, radius))
    return frame


def centered_text(draw, text, top, typeface, fill, width, spacing):
    box = draw.multiline_textbbox((0, 0), text, font=typeface, spacing=spacing, align="center")
    x = (width - (box[2] - box[0])) / 2 - box[0]
    draw.multiline_text((x, top - box[1]), text, font=typeface, fill=fill, spacing=spacing, align="center")
    return top + (box[3] - box[1])


def flag(height):
    image = Image.open(FLAG).convert("RGBA")
    image = image.resize((height * 2, height), Image.LANCZOS)
    image.putalpha(rounded_mask(image.size, round(height * 0.14)))
    return image


def made_for_sri_lanka(scale):
    typeface = font("Semibold", round(44 * scale))
    label = "Made for Sri Lanka"
    probe = ImageDraw.Draw(Image.new("RGBA", (1, 1)))
    box = probe.textbbox((0, 0), label, font=typeface)
    mark = flag(round(46 * scale))
    gap, pad, border = round(18 * scale), round(26 * scale), max(2, round(3 * scale))
    height = round(84 * scale)
    width = pad + mark.width + gap + (box[2] - box[0]) + pad
    pill = Image.new("RGBA", (width, height), (0, 0, 0, 0))
    draw = ImageDraw.Draw(pill)
    draw.rounded_rectangle((0, 0, width - 1, height - 1), radius=height // 2, fill=(255, 255, 255, 255), outline=INK, width=border)
    pill.alpha_composite(mark, (pad, (height - mark.height) // 2))
    draw.text((pad + mark.width + gap - box[0], (height - (box[3] - box[1])) // 2 - box[1]), label, font=typeface, fill=INK)
    return pill


def screenshot(name, title, subtitle, size, title_size, subtitle_size, phone_width, top_margin, badge=False):
    width, height = size
    scale = width / 1290
    canvas = gradient(size)
    decorate(canvas, scale)
    draw = ImageDraw.Draw(canvas)
    bottom = centered_text(draw, title, top_margin, font("Bold", title_size), INK, width, round(title_size * 0.12))
    bottom = centered_text(draw, subtitle, bottom + round(28 * scale), font("Medium", subtitle_size), INK + (190,), width, 0)
    if badge:
        pill = made_for_sri_lanka(scale)
        canvas.alpha_composite(pill, ((width - pill.width) // 2, bottom + round(34 * scale)))
        bottom += round(34 * scale) + pill.height
    device = phone(Image.open(SHOTS / f"{name}.png").convert("RGBA"), phone_width)
    top = bottom + round(70 * scale)
    shadow = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
    ImageDraw.Draw(shadow).rounded_rectangle(
        ((width - phone_width) / 2, top + 30 * scale, (width + phone_width) / 2, top + device.height + 30 * scale),
        radius=round(phone_width * 0.15), fill=(0, 60, 90, 90))
    canvas.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(40 * scale)))
    canvas.alpha_composite(device, ((width - phone_width) // 2, top))
    return canvas.convert("RGB")


def logo(text_size):
    typeface = ImageFont.truetype(str(FONTS / "Pacifico-Regular.ttf"), text_size)
    stroke = round(text_size * 0.09)
    probe = ImageDraw.Draw(Image.new("RGBA", (1, 1)))
    box = probe.textbbox((0, 0), "mila", font=typeface, stroke_width=stroke)
    image = Image.new("RGBA", (box[2] - box[0] + stroke * 2, box[3] - box[1] + stroke * 3), (0, 0, 0, 0))
    draw = ImageDraw.Draw(image)
    origin = (stroke - box[0], stroke - box[1])
    draw.text((origin[0], origin[1] + stroke), "mila", font=typeface, fill=INK, stroke_width=stroke, stroke_fill=INK)
    draw.text(origin, "mila", font=typeface, fill="white", stroke_width=stroke, stroke_fill=INK)
    return image


def feature_graphic():
    size = (1024, 500)
    canvas = gradient(size)
    layer = Image.new("RGBA", size, (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)
    draw.polygon(starburst((800, 250), 300), fill=LIME + (110,))
    for x, y, r, color in [(60, 60, 14, SUNNY), (980, 60, 10, HOT), (560, 460, 12, GRAPE), (520, 40, 9, HOT)]:
        draw.ellipse((x - r - 4, y - r - 4, x + r + 4, y + r + 4), fill=(255, 255, 255, 255))
        draw.ellipse((x - r, y - r, x + r, y + r), fill=color + (255,))
    canvas.alpha_composite(layer)
    mark = logo(118)
    canvas.alpha_composite(mark, (64, 70))
    draw = ImageDraw.Draw(canvas)
    draw.multiline_text((70, 70 + mark.height + 10), "Find the lowest\nprice, instantly", font=font("Bold", 50), fill=INK, spacing=4)
    canvas.alpha_composite(flag(26), (72, 70 + mark.height + 151))
    draw.text((72 + 62, 70 + mark.height + 150), "49 Sri Lankan stores. One search.", font=font("Medium", 26), fill=INK + (200,))
    device = phone(Image.open(SHOTS / "results.png").convert("RGBA"), 300)
    tilted = device.rotate(-8, resample=Image.BICUBIC, expand=True)
    shadow = Image.new("RGBA", size, (0, 0, 0, 0))
    shadow.alpha_composite(Image.new("RGBA", tilted.size, (0, 60, 90, 80)), (650, 80))
    mask = tilted.split()[3]
    shadow_layer = Image.new("RGBA", size, (0, 0, 0, 0))
    shadow_layer.paste((0, 60, 90, 90), (650, 70), mask)
    canvas.alpha_composite(shadow_layer.filter(ImageFilter.GaussianBlur(18)))
    canvas.alpha_composite(tilted, (640, 40))
    return canvas.convert("RGB")


def fitted_font(draw, text, name, size, max_width, spacing_ratio):
    while size > 10:
        typeface = font(name, size)
        box = draw.multiline_textbbox((0, 0), text, font=typeface, spacing=round(size * spacing_ratio))
        if box[2] - box[0] <= max_width:
            return typeface, size
        size -= 2
    return font(name, size), size


def tilted_phone(canvas, shot, phone_width, center, angle):
    device = phone(Image.open(SHOTS / f"{shot}.png").convert("RGBA"), phone_width)
    device = device.rotate(angle, resample=Image.BICUBIC, expand=True)
    left = round(center[0] - device.width / 2)
    top = round(center[1] - device.height / 2)
    shadow = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
    shadow.paste((0, 60, 90, 100), (left, top + round(phone_width * 0.04)), device.split()[3])
    canvas.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(phone_width * 0.05)))
    canvas.alpha_composite(device, (left, top))


def banner(size, title, subtitle, shots):
    width, height = size
    unit = height / 1000
    canvas = gradient(size)
    layer = Image.new("RGBA", size, (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)
    draw.polygon(starburst((width * 0.74, height * 0.5), height * 0.5), fill=LIME + (110,))
    draw.polygon(starburst((width * 0.04, height * 0.92), height * 0.2), fill=LIME + (90,))
    for x, y, r, color in [(0.04, 0.08, 16, SUNNY), (0.96, 0.07, 12, HOT), (0.5, 0.93, 14, GRAPE), (0.46, 0.06, 10, HOT), (0.97, 0.9, 16, SUNNY)]:
        cx, cy, rr = width * x, height * y, r * unit
        draw.ellipse((cx - rr - 5 * unit, cy - rr - 5 * unit, cx + rr + 5 * unit, cy + rr + 5 * unit), fill=(255, 255, 255, 255))
        draw.ellipse((cx - rr, cy - rr, cx + rr, cy + rr), fill=color + (255,))
    canvas.alpha_composite(layer)

    text_left = round(width * 0.07)
    text_width = round(width * 0.39)
    draw = ImageDraw.Draw(canvas)
    title_font, title_size = fitted_font(draw, title, "Bold", round(120 * unit), text_width, 0.1)
    subtitle_font, _ = fitted_font(draw, subtitle, "Medium", round(48 * unit), text_width, 0)
    mark = logo(round(title_size * 1.9))
    pill = made_for_sri_lanka(title_size / 110)
    title_box = draw.multiline_textbbox((0, 0), title, font=title_font, spacing=round(title_size * 0.1))
    subtitle_box = draw.textbbox((0, 0), subtitle, font=subtitle_font)
    gaps = [round(title_size * 0.25), round(title_size * 0.35), round(title_size * 0.5)]
    block = mark.height + gaps[0] + (title_box[3] - title_box[1]) + gaps[1] + (subtitle_box[3] - subtitle_box[1]) + gaps[2] + pill.height
    top = round((height - block) / 2)
    canvas.alpha_composite(mark, (text_left - round(title_size * 0.08), top))
    top += mark.height + gaps[0]
    draw.multiline_text((text_left - title_box[0], top - title_box[1]), title, font=title_font, fill=INK, spacing=round(title_size * 0.1))
    top += title_box[3] - title_box[1] + gaps[1]
    draw.text((text_left - subtitle_box[0], top - subtitle_box[1]), subtitle, font=subtitle_font, fill=INK + (200,))
    top += subtitle_box[3] - subtitle_box[1] + gaps[2]
    canvas.alpha_composite(pill, (text_left, top))

    phone_width = round(min(height * 0.39, width * 0.19))
    side_width = round(phone_width * 0.86)
    center_x = width * 0.735
    center_y = height * 0.5
    tilted_phone(canvas, shots[0], side_width, (center_x - phone_width * 0.68, center_y + height * 0.03), 7)
    tilted_phone(canvas, shots[2], side_width, (center_x + phone_width * 0.68, center_y + height * 0.03), -7)
    tilted_phone(canvas, shots[1], phone_width, (center_x, center_y), 0)
    return canvas.convert("RGB")


def main():
    app_store = OUT / "app_store" / "iphone_6.9"
    app_store_small = OUT / "app_store" / "iphone_6.3"
    search_results = OUT / "app_store" / "search_results"
    header = OUT / "app_store" / "header"
    play_store = OUT / "play_store" / "phone"
    for folder in (app_store, app_store_small, search_results, header, play_store):
        folder.mkdir(parents=True, exist_ok=True)
    for index, (name, title, subtitle) in enumerate(SCREENS, start=1):
        badge = index == 1
        screenshot(name, title, subtitle, (1290, 2796), 102, 50, 1040, 170, badge).save(app_store / f"{index:02d}-{name}.png")
        screenshot(name, title, subtitle, (1206, 2622), 95, 47, 972, 159, badge).save(app_store_small / f"{index:02d}-{name}.png")
        screenshot(name, title, subtitle, (1080, 1920), 70, 34, 640 if badge else 690, 100, badge).save(play_store / f"{index:02d}-{name}.png")
    for width, height in [(5244, 2950), (3840, 2560), (1920, 1280)]:
        banner((width, height), "Every store's price,\nside by side", "One search across 49 Sri Lankan stores", ("home", "results", "radar")).save(search_results / f"search-results-{width}x{height}.png")
    for width, height in [(5244, 2950), (3840, 1646)]:
        banner((width, height), "Find the lowest\nprice, instantly", "One search across 49 Sri Lankan stores", ("radar", "home", "results")).save(header / f"header-{width}x{height}.png")
    feature_graphic().save(OUT / "play_store" / "feature-graphic-1024x500.png")
    icon = Image.open(ICON).convert("RGB")
    icon.resize((512, 512), Image.LANCZOS).save(OUT / "play_store" / "app-icon-512.png")
    icon.save(OUT / "app_store" / "app-icon-1024.png")


main()
