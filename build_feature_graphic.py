"""Compose a 1024x500 Play Store feature graphic from the app icon.

This is the alternative to prepare_play_assets.py's --feature path: that one
resizes supplied artwork, this one builds a banner from the icon plus a title.
They write different filenames so running both never silently clobbers the
other's output — pick whichever you want to upload.

The banner's typography is part of the design, so a missing font is a hard
error rather than a silent downgrade to Pillow's bitmap default (which ignores
the requested size and would ship a visibly wrong image).

Usage:
    python build_feature_graphic.py [--font C:/Windows/Fonts/segoeuib.ttf]
"""

import argparse
import os

from PIL import Image, ImageDraw, ImageFont

REPO_ROOT = os.path.dirname(os.path.abspath(__file__))
DEFAULT_OUTPUT_DIR = os.path.join(REPO_ROOT, 'play_store_assets')
# Deliberately distinct from prepare_play_assets.py's feature_graphic_1024x500.png.
DEFAULT_OUTPUT_NAME = 'feature_graphic_1024x500_composed.png'

CANVAS_SIZE = (1024, 500)
ICON_SIZE = 340
ICON_X = 220
FONT_SIZE = 95
TITLE = 'Screen Rest'
FALLBACK_BACKGROUND = (15, 23, 42, 255)  # Slate 900

CANDIDATE_FONTS = (
    'C:/Windows/Fonts/segoeuib.ttf',
    'C:/Windows/Fonts/arialbd.ttf',
    '/System/Library/Fonts/Supplemental/Arial Bold.ttf',
    '/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',
)


def load_font(explicit_path):
    """Return a truetype font at FONT_SIZE, or raise with what was tried."""
    candidates = (explicit_path,) if explicit_path else CANDIDATE_FONTS
    for path in candidates:
        try:
            return ImageFont.truetype(path, FONT_SIZE)
        except OSError:
            continue

    raise SystemExit(
        'No usable %dpx font found. Tried: %s\nPass one with --font.'
        % (FONT_SIZE, ', '.join(candidates))
    )


def pick_background(icon):
    """Match the icon's corner colour so the banner blends into it."""
    corner_pixel = icon.getpixel((0, 0))
    if corner_pixel[3] < 255:
        return FALLBACK_BACKGROUND
    return corner_pixel


def build_banner(icon_path, font):
    icon = Image.open(icon_path).convert('RGBA')
    background = pick_background(icon)

    canvas = Image.new('RGBA', CANVAS_SIZE, background)
    resized_icon = icon.resize((ICON_SIZE, ICON_SIZE), Image.Resampling.LANCZOS)
    icon_y = (CANVAS_SIZE[1] - ICON_SIZE) // 2
    canvas.paste(resized_icon, (ICON_X, icon_y), resized_icon)

    brightness = (background[0] * 299 + background[1] * 587 + background[2] * 114) / 1000
    text_color = (255, 255, 255, 255) if brightness < 128 else (30, 30, 30, 255)

    draw = ImageDraw.Draw(canvas)
    bbox = draw.textbbox((0, 0), TITLE, font=font)
    text_height = bbox[3] - bbox[1]

    text_x = ICON_X + ICON_SIZE + 60
    text_y = (CANVAS_SIZE[1] - text_height) // 2 - 20  # slight optical adjustment
    draw.text((text_x, text_y), TITLE, fill=text_color, font=font)

    return canvas


def parse_args():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--font', help='Path to a truetype font for the banner title.')
    parser.add_argument('--output-dir', default=DEFAULT_OUTPUT_DIR,
                        help='Directory holding app_icon_512x512.png and receiving the banner.')
    parser.add_argument('--output-name', default=DEFAULT_OUTPUT_NAME,
                        help='Filename for the composed banner.')
    return parser.parse_args()


def main():
    args = parse_args()

    icon_path = os.path.join(args.output_dir, 'app_icon_512x512.png')
    if not os.path.isfile(icon_path):
        raise SystemExit(
            'Missing ' + icon_path + '. Run prepare_play_assets.py first.'
        )

    font = load_font(args.font)
    banner = build_banner(icon_path, font)

    # Saved as RGB: the Play Store feature graphic must be 24-bit.
    output_path = os.path.join(args.output_dir, args.output_name)
    banner.convert('RGB').save(output_path, format='PNG')
    print('Saved ' + output_path)


if __name__ == '__main__':
    main()
