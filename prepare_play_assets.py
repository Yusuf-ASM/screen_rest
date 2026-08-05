"""Resize source artwork into the exact dimensions the Play Store requires.

Both inputs must be supplied; the script fails rather than skipping, so it can
never report success while leaving stale assets in place.

Usage:
    python prepare_play_assets.py --icon path/to/icon.png --feature path/to/feature.png
"""

import argparse
import os

from PIL import Image

REPO_ROOT = os.path.dirname(os.path.abspath(__file__))
DEFAULT_OUTPUT_DIR = os.path.join(REPO_ROOT, 'play_store_assets')

ICON_SIZE = (512, 512)
FEATURE_SIZE = (1024, 500)

# Play Store limits: the icon must be a 32-bit PNG of at most 1MB, and the
# feature graphic must be 24-bit (no alpha channel).
ICON_MAX_BYTES = 1024 * 1024
FEATURE_FLATTEN_BACKGROUND = (15, 23, 42)  # Slate 900


def resize_icon(source_path, output_dir):
    """Write the 512x512 32-bit PNG icon the Play Store listing requires."""
    image = Image.open(source_path)
    resized = image.resize(ICON_SIZE, Image.Resampling.LANCZOS).convert('RGBA')

    output_path = os.path.join(output_dir, 'app_icon_512x512.png')
    resized.save(output_path, format='PNG', optimize=True)

    size_bytes = os.path.getsize(output_path)
    if size_bytes > ICON_MAX_BYTES:
        os.remove(output_path)
        raise SystemExit(
            'Icon is %d bytes, over the Play Store limit of %d. '
            'Simplify the source art or pre-compress it: %s'
            % (size_bytes, ICON_MAX_BYTES, source_path)
        )

    print('Saved ' + output_path)
    return output_path


def resize_feature_graphic(source_path, output_dir):
    """Centre-crop to the 1024:500 aspect ratio, then resize to exact pixels."""
    image = Image.open(source_path).convert('RGBA')

    target_ratio = FEATURE_SIZE[0] / FEATURE_SIZE[1]
    source_ratio = image.width / image.height

    if source_ratio > target_ratio:
        cropped_width = int(target_ratio * image.height)
        offset = (image.width - cropped_width) // 2
        image = image.crop((offset, 0, image.width - offset, image.height))
    else:
        cropped_height = int(image.width / target_ratio)
        offset = (image.height - cropped_height) // 2
        image = image.crop((0, offset, image.width, image.height - offset))

    resized = image.resize(FEATURE_SIZE, Image.Resampling.LANCZOS)

    # The feature graphic must be 24-bit, so composite any transparency onto a
    # solid background rather than dropping the alpha channel (which would let
    # transparent pixels fall back to whatever RGB happened to sit under them).
    flattened = Image.new('RGB', FEATURE_SIZE, FEATURE_FLATTEN_BACKGROUND)
    flattened.paste(resized, (0, 0), resized)

    output_path = os.path.join(output_dir, 'feature_graphic_1024x500.png')
    flattened.save(output_path, format='PNG')
    print('Saved ' + output_path)
    return output_path


def parse_args():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--icon', required=True, help='Source app icon image.')
    parser.add_argument('--feature', required=True, help='Source feature graphic image.')
    parser.add_argument('--output-dir', default=DEFAULT_OUTPUT_DIR,
                        help='Directory to write processed assets into.')
    return parser.parse_args()


def main():
    args = parse_args()

    for label, path in (('icon', args.icon), ('feature graphic', args.feature)):
        if not os.path.isfile(path):
            raise SystemExit('Missing ' + label + ' source image: ' + path)

    os.makedirs(args.output_dir, exist_ok=True)
    resize_icon(args.icon, args.output_dir)
    resize_feature_graphic(args.feature, args.output_dir)


if __name__ == '__main__':
    main()
