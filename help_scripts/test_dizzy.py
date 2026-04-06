from PIL import Image, ImageDraw
import math

def draw_star(draw, center, size, color, rotation=0):
    cx, cy = center
    points = []
    for i in range(10):
        angle = i * math.pi / 5 - math.pi / 2 + rotation
        r = size if i % 2 == 0 else size / 2
        points.append((cx + r * math.cos(angle), cy + r * math.sin(angle)))
    draw.polygon(points, fill=color, outline="black")

def draw_x(draw, center, size, color="black", width=5):
    cx, cy = int(center[0]), int(center[1])
    size = int(size)
    draw.line((cx - size, cy - size, cx + size, cy + size), fill=color, width=width)
    draw.line((cx - size, cy + size, cx + size, cy - size), fill=color, width=width)


def apply_dizzy(img_path, out_path):
    img = Image.open(img_path).convert("RGBA")
    
    # Apply ghosting effect first
    w, h = img.size
    dizzy = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    
    base = img.copy()
    if len(base.getbands()) == 4:
        base.putalpha(base.split()[3].point(lambda p: int(p * 0.75)))
    dizzy.paste(base, (0, 0), base)
    
    left_ghost = img.copy()
    if len(left_ghost.getbands()) == 4:
        left_ghost.putalpha(left_ghost.split()[3].point(lambda p: int(p * 0.35)))
    dizzy.paste(left_ghost, (-12, 0), left_ghost)
    
    right_ghost = img.copy()
    if len(right_ghost.getbands()) == 4:
        right_ghost.putalpha(right_ghost.split()[3].point(lambda p: int(p * 0.35)))
    dizzy.paste(right_ghost, (12, 0), right_ghost)
    
    # Use dizzy for remaining drawings
    bbox = img.getbbox() # use original img bbox
    if not bbox:
        return
    min_x, min_y, max_x, max_y = bbox
    char_w = max_x - min_x
    char_h = max_y - min_y
    head_center_x = min_x + char_w // 2
    head_top = min_y
    
    draw = ImageDraw.Draw(dizzy)
    
    # 0. Draw a swirl/ellipse behind stars
    star_size = max(10, char_w * 0.08)
    star_y = max(int(star_size), int(head_top - star_size * 2))
    ellipse_box = [head_center_x - star_size*3, star_y - star_size*1.5,
                   head_center_x + star_size*3, star_y + star_size*1.5]
    draw.ellipse(ellipse_box, outline="white", width=max(1, int(char_w*0.01)))
    
    # 1. Draw floating stars on head with varying rotation
    draw_star(draw, (head_center_x, star_y - star_size*1.2), star_size*1.2, "yellow", rotation=0.5)
    draw_star(draw, (head_center_x - star_size*2.5, star_y), star_size*0.9, "yellow", rotation=-0.8)
    draw_star(draw, (head_center_x + star_size*2.5, star_y), star_size, "yellow", rotation=0.3)
    
    # 2. Find eyes and draw X
    left_eye_pixels = []
    right_eye_pixels = []
    
    search_top = min_y + int(char_h * 0.1)
    search_bottom = min_y + int(char_h * 0.4)
    
    pixels = img.load()
    for y in range(search_top, search_bottom):
        for x in range(min_x, head_center_x):
            p = pixels[x, y]
            if len(p) >= 4 and p[3] > 128:
                if p[0] > 220 and p[1] > 220 and p[2] > 220: # quite white
                    left_eye_pixels.append((x, y))
                    
        for x in range(head_center_x, max_x):
            p = pixels[x, y]
            if len(p) >= 4 and p[3] > 128:
                if p[0] > 220 and p[1] > 220 and p[2] > 220:
                    right_eye_pixels.append((x, y))
                    
    x_size = max(25, char_w * 0.18)
    x_width = max(8, int(char_w * 0.08))
    
    if len(left_eye_pixels) > 10:
        lx = sum(p[0] for p in left_eye_pixels) / len(left_eye_pixels)
        ly = sum(p[1] for p in left_eye_pixels) / len(left_eye_pixels)
        draw_x(draw, (lx, ly), x_size, "black", x_width)
    else:
        lx = head_center_x - char_w * 0.15
        ly = head_top + char_h * 0.2
        draw_x(draw, (lx, ly), x_size, "black", x_width)
        
    if len(right_eye_pixels) > 10:
        rx = sum(p[0] for p in right_eye_pixels) / len(right_eye_pixels)
        ry = sum(p[1] for p in right_eye_pixels) / len(right_eye_pixels)
        draw_x(draw, (rx, ry), x_size, "black", x_width)
    else:
        rx = head_center_x + char_w * 0.15
        ry = head_top + char_h * 0.2
        draw_x(draw, (rx, ry), x_size, "black", x_width)

    img = dizzy
    img.save(out_path)
    print("Dizzy saved to", out_path)

apply_dizzy("assets/mole.png", "test_out.png")
