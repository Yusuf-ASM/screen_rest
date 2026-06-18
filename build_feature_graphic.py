import os
from PIL import Image, ImageDraw, ImageFont, ImageFilter

output_dir = 'e:/Codes/Hobby/screen_rest/play_store_assets'
icon_path = os.path.join(output_dir, 'app_icon_512x512.png')

# Load the current app icon
icon = Image.open(icon_path).convert("RGBA")

# Sample the top-left pixel to match the background color seamlessly
# If the icon is mostly transparent there, we'll fallback to our elegant dark slate.
sample_pixel = icon.getpixel((0, 0))
if sample_pixel[3] < 255:  # If it's transparent
    bg_color = (15, 23, 42, 255) # Slate 900
else:
    bg_color = sample_pixel

# Create the exact 1024x500 canvas Play Store requires
canvas_w, canvas_h = 1024, 500
canvas = Image.new('RGBA', (canvas_w, canvas_h), bg_color)

# Scale the icon down to fit nicely inside the banner
icon_size = 340
icon_resized = icon.resize((icon_size, icon_size), Image.Resampling.LANCZOS)

# Calculate positions (Icon on the left, Text on the right)
icon_x = 220
icon_y = (canvas_h - icon_size) // 2

# Paste the icon
canvas.paste(icon_resized, (icon_x, icon_y), icon_resized)

# Setup text
text = "Screen Rest"
try:
    font = ImageFont.truetype("C:/Windows/Fonts/segoeuib.ttf", 95)
except:
    try:
        font = ImageFont.truetype("C:/Windows/Fonts/arialbd.ttf", 95)
    except:
        font = ImageFont.load_default()

draw = ImageDraw.Draw(canvas)

# Let's see if the background is dark or light to choose text color
brightness = (bg_color[0]*299 + bg_color[1]*587 + bg_color[2]*114) / 1000
text_color = (255, 255, 255, 255) if brightness < 128 else (30, 30, 30, 255)

try:
    bbox = draw.textbbox((0,0), text, font=font)
    text_w = bbox[2] - bbox[0]
    text_h = bbox[3] - bbox[1]
    
    # Position text to the right of the icon
    text_x = icon_x + icon_size + 60
    text_y = (canvas_h - text_h) // 2 - 20 # slight optical adjustment
    
    draw.text((text_x, text_y), text, fill=text_color, font=font)
except Exception as e:
    draw.text((icon_x + icon_size + 60, 200), text, fill=text_color, font=font)

# Save the perfect feature graphic
out_path = os.path.join(output_dir, 'feature_graphic_1024x500.png')
canvas.convert("RGB").save(out_path, format="PNG", quality=100)
print("Successfully generated new feature graphic matching the app icon!")
