import os
import glob
from PIL import Image, ImageDraw, ImageFilter, ImageFont

input_dir = 'e:/Codes/Hobby/screen_rest/screenshots'
output_dir = 'e:/Codes/Hobby/screen_rest/screenshots/promo'
os.makedirs(output_dir, exist_ok=True)

bg_color = (15, 23, 42) # Elegant slate-900
text_color = (248, 250, 252) # Clean white/slate-50
border_radius = 45 # Typical phone corner radius

# We'll assign a sleek marketing caption to each of the 6 screenshots
captions = {
    "1.png": "Rest Your Eyes",
    "2.png": "Customizable Timers",
    "3.png": "Works in the Background",
    "4.png": "Beautiful Dark Mode",
    "5.png": "Multiple Languages",
    "6.png": "Protect Your Vision"
}

# Try to load Segoe UI Bold (default modern Windows font), fallback to Arial Bold
try:
    font = ImageFont.truetype("C:/Windows/Fonts/segoeuib.ttf", 90)
except:
    try:
        font = ImageFont.truetype("C:/Windows/Fonts/arialbd.ttf", 90)
    except:
        font = ImageFont.load_default()

for img_path in glob.glob(os.path.join(input_dir, '*.png')):
    if 'promo' in img_path: continue
    
    filename = os.path.basename(img_path)
    caption_text = captions.get(filename, "Screen Rest")
    
    img = Image.open(img_path).convert("RGBA")
    w, h = img.size
    
    # Create mask for rounded corners
    mask = Image.new('L', (w, h), 0)
    draw = ImageDraw.Draw(mask)
    draw.rounded_rectangle((0, 0, w, h), radius=border_radius, fill=255)
    
    # Apply rounded corners
    rounded_img = Image.new('RGBA', (w, h), (0,0,0,0))
    rounded_img.paste(img, (0,0), mask=mask)
    
    # Canvas padding
    padding_x = int(w * 0.15)
    
    # Make room for text at the top
    top_padding = int(h * 0.25)
    bottom_padding = int(h * 0.1)
    
    canvas_w = w + padding_x * 2
    canvas_h = h + top_padding + bottom_padding
    
    # Create canvas
    canvas = Image.new('RGBA', (canvas_w, canvas_h), bg_color)
    canvas_draw = ImageDraw.Draw(canvas)
    
    # Draw text centered at the top
    try:
        bbox = canvas_draw.textbbox((0,0), caption_text, font=font)
        text_w = bbox[2] - bbox[0]
        text_h = bbox[3] - bbox[1]
        text_x = (canvas_w - text_w) / 2
        # Position text halfway between the top of the canvas and the top of the phone
        text_y = (top_padding / 2) - (text_h / 2)
        canvas_draw.text((text_x, text_y), caption_text, fill=text_color, font=font)
    except Exception as e:
        # Fallback if textbbox is missing in older PIL
        canvas_draw.text((padding_x, top_padding / 3), caption_text, fill=text_color, font=font)
    
    # Create shadow
    shadow = Image.new('RGBA', (canvas_w, canvas_h), (0,0,0,0))
    shadow_draw = ImageDraw.Draw(shadow)
    shadow_offset_y = 15
    shadow_blur = 30
    shadow_rect = (padding_x, top_padding + shadow_offset_y, padding_x + w, top_padding + h + shadow_offset_y)
    shadow_draw.rounded_rectangle(shadow_rect, radius=border_radius, fill=(0,0,0,150))
    shadow = shadow.filter(ImageFilter.GaussianBlur(shadow_blur))
    
    # Composite shadow and image
    canvas = Image.alpha_composite(canvas, shadow)
    canvas.paste(rounded_img, (padding_x, top_padding), rounded_img)
    
    out_name = "promo_" + filename
    canvas.convert("RGB").save(os.path.join(output_dir, out_name), quality=100)
    print(f"Saved {out_name} with text '{caption_text}'")
