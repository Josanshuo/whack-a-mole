import os
import colorsys
import shutil
from PIL import Image

def hue_shift_image(img_path, target_hue, keep_whites_blacks=True):
    img = Image.open(img_path).convert("RGBA")
    hue_offset = target_hue / 360.0
    
    pixels = img.load()
    width, height = img.size
    for y in range(height):
        for x in range(width):
            r, g, b, a = pixels[x, y]
            if a == 0:
                continue
                
            # Convert to HSV (values are 0.0 to 1.0)
            h, s, v = colorsys.rgb_to_hsv(r/255.0, g/255.0, b/255.0)
            
            # Protect pure whites (eyes/teeth) and blacks/dark greys (outlines/marks)
            is_black = v < 0.18
            is_white = v > 0.8 and s < 0.15
            
            if keep_whites_blacks and (is_black or is_white):
                continue
            
            # Shift hue continuously over 360 spectrum
            h = (h + hue_offset) % 1.0
            
            # Convert back to RGB space
            new_r, new_g, new_b = colorsys.hsv_to_rgb(h, s, v)
            pixels[x, y] = (int(new_r*255), int(new_g*255), int(new_b*255), a)
            
    return img

def main():
    if not os.path.exists("../assets/mole.png") or not os.path.exists("../assets/mole_dizzy.png"):
        print("Source files missing. Did you run this from help_scripts?")
        return

    # Original retains index 0
    shutil.copyfile("../assets/mole.png", "../assets/mole_0.png")
    shutil.copyfile("../assets/mole_dizzy.png", "../assets/mole_dizzy_0.png")
    
    # Generate indices 1 to 9 (9 new unique pallet variants)
    # Divvy up 360 degrees equally to maximize visual distinctiveness
    for i in range(1, 10):
        hue = i * (360 / 10.0)
        
        shifted1 = hue_shift_image("../assets/mole.png", hue)
        shifted1.save(f"../assets/mole_{i}.png", "PNG")
        
        shifted2 = hue_shift_image("../assets/mole_dizzy.png", hue)
        shifted2.save(f"../assets/mole_dizzy_{i}.png", "PNG")
        print(f"Synthesized and exported computational style {i} at {(hue):.0f} deg shift")

main()
