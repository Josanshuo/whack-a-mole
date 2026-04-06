import math
from PIL import Image

def get_nose(img):
    width, height = img.size
    pixels = img.load()
    min_x, max_x = width, 0
    min_y, max_y = height, 0
    xs, ys = [], []
    for y in range(height):
        for x in range(width):
            r, g, b, a = pixels[x, y]
            # Nose pink bounds: bright red, low green/blue
            if r > 200 and g < 150 and b < 150 and a > 100:
                min_x = min(min_x, x)
                max_x = max(max_x, x)
                min_y = min(min_y, y)
                max_y = max(max_y, y)
                xs.append(x)
                ys.append(y)
    if xs:
        return sum(xs)/len(xs), sum(ys)/len(ys), (max_x - min_x)
    return width/2.0, height/2.0, 100.0

def fix():
    img_normal = Image.open("assets/mole.png").convert("RGBA")
    img_dizzy = Image.open("assets/mole_dizzy.png").convert("RGBA")
    
    nx1, ny1, nw1 = get_nose(img_normal)
    nx2, ny2, nw2 = get_nose(img_dizzy)
    
    # 1. Scale dizzy mole so its nose width exactly matches normal mole's nose
    scale = float(nw1) / float(nw2)
    new_w = int(img_dizzy.size[0] * scale)
    new_h = int(img_dizzy.size[1] * scale)
    img_dizzy = img_dizzy.resize((new_w, new_h), Image.LANCZOS)
    
    # Scaled nose coords
    nx2 = nx2 * scale
    ny2 = ny2 * scale
    
    # 2. Pad the dizzy mole canvas so that the vector from (Center X, Center Y) to Nose matches normal
    cw1, ch1 = img_normal.size[0] / 2.0, img_normal.size[1] / 2.0
    dx1 = nx1 - cw1
    dy1 = ny1 - ch1
    
    target_cx = nx2 - dx1
    target_cy = ny2 - dy1
    
    # We need a symmetric canvas around (target_cx, target_cy) that totally encompasses the image.
    half_w = max(target_cx, new_w - target_cx)
    half_h = max(target_cy, new_h - target_cy)
    
    canvas_w = int(math.ceil(half_w * 2))
    canvas_h = int(math.ceil(half_h * 2))
    
    paste_x = int(math.ceil(half_w - target_cx))
    paste_y = int(math.ceil(half_h - target_cy))
    
    final_img = Image.new("RGBA", (canvas_w, canvas_h), (0, 0, 0, 0))
    final_img.paste(img_dizzy, (paste_x, paste_y), img_dizzy)
    
    final_img.save("assets/mole_dizzy.png", "PNG")
    print(f"Normal Nose: ({nx1:.1f}, {ny1:.1f}) | Offset from Center: ({dx1:.1f}, {dy1:.1f})")
    print(f"Original Dizzy Nose (scaled): ({nx2:.1f}, {ny2:.1f})")
    print(f"New Canvas: {canvas_w}x{canvas_h}, Pasted at ({paste_x}, {paste_y})")
    print(f"Resulting Dizzy Nose Offset from New Center: ({paste_x + nx2 - canvas_w/2.0:.1f}, {paste_y + ny2 - canvas_h/2.0:.1f})")

try:
    fix()
except Exception as e:
    print("Error:", e)
