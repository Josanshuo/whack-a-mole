import math
from PIL import Image, ImageDraw

CANVAS_WIDTH = 524
CANVAS_HEIGHT = 775
HOLE_BOTTOM_Y = 620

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

def create_dizzy_effect(img):
    """
    Generate a programmatic dizzy effect: 
    Stars floating on head, X shape for eyes, and ghosting double-vision motion
    """
    w, h = img.size
    dizzy = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    
    # 0. Apply ghosting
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

    bbox = img.getbbox()
    if not bbox:
        return dizzy
        
    min_x, min_y, max_x, max_y = bbox
    char_w = max_x - min_x
    char_h = max_y - min_y
    head_center_x = min_x + char_w // 2
    head_top = min_y
    
    draw = ImageDraw.Draw(dizzy)
    
    # 0.5 Draw a swirl/ellipse behind stars to emphasize motion
    star_size = max(10, char_w * 0.08)
    star_y = max(int(star_size), int(head_top - star_size * 2))
    ellipse_box = [head_center_x - star_size*3, star_y - star_size*1.5,
                   head_center_x + star_size*3, star_y + star_size*1.5]
    draw.ellipse(ellipse_box, outline="white", width=max(1, int(char_w*0.01)))
    
    # 1. Draw floating stars on head with varing rotation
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
    
    # Draw Left X
    if len(left_eye_pixels) > 10:
        lx = sum(p[0] for p in left_eye_pixels) / len(left_eye_pixels)
        ly = sum(p[1] for p in left_eye_pixels) / len(left_eye_pixels)
        draw_x(draw, (lx, ly), x_size, "black", x_width)
    else:
        lx = head_center_x - char_w * 0.15
        ly = head_top + char_h * 0.2
        draw_x(draw, (lx, ly), x_size, "black", x_width)
        
    # Draw Right X
    if len(right_eye_pixels) > 10:
        rx = sum(p[0] for p in right_eye_pixels) / len(right_eye_pixels)
        ry = sum(p[1] for p in right_eye_pixels) / len(right_eye_pixels)
        draw_x(draw, (rx, ry), x_size, "black", x_width)
    else:
        rx = head_center_x + char_w * 0.15
        ry = head_top + char_h * 0.2
        draw_x(draw, (rx, ry), x_size, "black", x_width)

    return dizzy

def process_and_align_image(img, scale_factor, x_offset_manual, y_offset_manual):
    # Scale image to fit within CANVAS_WIDTH x HOLE_BOTTOM_Y while preserving aspect ratio
    w, h = img.size
    
    scale_w = CANVAS_WIDTH / float(w)
    scale_h = HOLE_BOTTOM_Y / float(h)
    
    scale = min(scale_w, scale_h) * scale_factor
    
    new_w = max(1, int(w * scale))
    new_h = max(1, int(h * scale))
    
    resized = img.resize((new_w, new_h), Image.LANCZOS)
    
    final_canvas = Image.new("RGBA", (CANVAS_WIDTH, CANVAS_HEIGHT), (0, 0, 0, 0))
    
    x_pos = (CANVAS_WIDTH - new_w) // 2 + x_offset_manual
    y_pos = HOLE_BOTTOM_Y - new_h + y_offset_manual
    
    final_canvas.paste(resized, (x_pos, y_pos), resized)
    return final_canvas

def main():
    parser = argparse.ArgumentParser(description="Replace the 10 mole characters with exactly 10 new custom characters.")
    parser.add_argument("normals", nargs=10, help="Exactly 10 normal character images")
    parser.add_argument("--dizzys", nargs=10, required=False, help="Exactly 10 dizzy character images. If not provided, dizzy variants are auto-generated.")
    parser.add_argument("--scale", type=float, default=1.0, help="Adjustment scale factor (default: 1.0)")
    parser.add_argument("--offset-x", type=int, default=0, help="Manual X offset adjustment (default: 0)")
    parser.add_argument("--offset-y", type=int, default=0, help="Manual Y offset adjustment (default: 0)")
    
    args = parser.parse_args()
    
    for path in args.normals:
        if not os.path.exists(path):
            print(f"Error: Provided normal image '{path}' does not exist.")
            sys.exit(1)
            
    if args.dizzys:
        for path in args.dizzys:
            if not os.path.exists(path):
                print(f"Error: Provided dizzy image '{path}' does not exist.")
                sys.exit(1)
                
    script_dir = os.path.dirname(os.path.abspath(__file__))
    assets_dir = os.path.normpath(os.path.join(script_dir, "..", "assets"))
    
    if not os.path.exists(assets_dir):
        print(f"Error: Assets directory not found at {assets_dir}")
        sys.exit(1)
    
    print("\nProcessing 10 normal images and corresponding dizzy frames...")
    
    for i in range(10):
        normal_path = args.normals[i]
        try:
            img_normal = Image.open(normal_path).convert("RGBA")
        except Exception as e:
            print(f"Failed to open {normal_path}: {e}")
            sys.exit(1)
            
        aligned_normal = process_and_align_image(img_normal, args.scale, args.offset_x, args.offset_y)
        
        # Save mole_{i}.png
        aligned_normal.save(os.path.join(assets_dir, f"mole_{i}.png"), "PNG")
        if i == 0:
            aligned_normal.save(os.path.join(assets_dir, "mole.png"), "PNG") # fallback
            
        if args.dizzys:
            dizzy_path = args.dizzys[i]
            try:
                img_dizzy = Image.open(dizzy_path).convert("RGBA")
            except Exception as e:
                print(f"Failed to open {dizzy_path}: {e}")
                sys.exit(1)
                
            aligned_dizzy = process_and_align_image(img_dizzy, args.scale, args.offset_x, args.offset_y)
        else:
            # Generate programmatic dizzy effect BEFORE canvas alignment to ensure effect doesn't clip
            gen_dizzy = create_dizzy_effect(img_normal)
            aligned_dizzy = process_and_align_image(gen_dizzy, args.scale, args.offset_x, args.offset_y)
            
        aligned_dizzy.save(os.path.join(assets_dir, f"mole_dizzy_{i}.png"), "PNG")
        if i == 0:
            aligned_dizzy.save(os.path.join(assets_dir, "mole_dizzy.png"), "PNG") # fallback
            
        print(f"[{i+1}/10] Output saved for index {i}.")
        
    print("\nSUCCESS! Replaced all 10 characters.")
    print("The game will now use your exact provided variations!")

if __name__ == '__main__':
    main()
