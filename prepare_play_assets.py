import os
from PIL import Image

output_dir = 'e:/Codes/Hobby/screen_rest/play_store_assets'
os.makedirs(output_dir, exist_ok=True)

# 1. Process App Icon (Must be 512x512)
icon_src = r'C:\Users\0000\.gemini\antigravity\brain\9b2d17cc-726b-47a8-8bbf-b404845d49de\screen_rest_app_icon_v6_1781795694864.png'
if os.path.exists(icon_src):
    img = Image.open(icon_src)
    # Resize exactly to 512x512
    img_resized = img.resize((512, 512), Image.Resampling.LANCZOS)
    # Convert to RGBA and save as 32-bit PNG (Play Store requirement)
    img_resized = img_resized.convert("RGBA")
    img_resized.save(os.path.join(output_dir, 'app_icon_512x512.png'), format="PNG")
    print("Saved app_icon_512x512.png")

# 2. Process Feature Graphic (Must be 1024x500)
feature_src = r'C:\Users\0000\.gemini\antigravity\brain\9b2d17cc-726b-47a8-8bbf-b404845d49de\feature_graphic_1781802208496.png'
if os.path.exists(feature_src):
    img = Image.open(feature_src).convert("RGBA")
    
    # We need to crop/resize to exactly 1024x500. 
    # Let's crop it to the 1024:500 aspect ratio first, then resize.
    target_ratio = 1024 / 500.0
    img_ratio = img.width / img.height
    
    if img_ratio > target_ratio:
        # Image is too wide, crop width
        new_width = int(target_ratio * img.height)
        offset = (img.width - new_width) / 2
        img = img.crop((offset, 0, img.width - offset, img.height))
    else:
        # Image is too tall, crop height
        new_height = int(img.width / target_ratio)
        offset = (img.height - new_height) / 2
        img = img.crop((0, offset, img.width, img.height - offset))
        
    img_resized = img.resize((1024, 500), Image.Resampling.LANCZOS)
    img_resized.save(os.path.join(output_dir, 'feature_graphic_1024x500.png'), format="PNG")
    print("Saved feature_graphic_1024x500.png")
