from PIL import Image
import math

def fix_perfect():
    img_dizzy = Image.open("assets/mole_dizzy.png").convert("RGBA")
    
    # 1. Scale image so its height is exactly 775
    target_h = 775
    scale = target_h / float(img_dizzy.size[1])
    new_w = int(img_dizzy.size[0] * scale)
    new_img = img_dizzy.resize((new_w, target_h), Image.LANCZOS)
    
    # Normal snout offset from center = -26.2
    # In original dizzy, snout_x was 300
    scaled_snout_x = 300.0 * scale
    
    # We want a canvas W where (scaled_snout_x + pad_l) - W/2 = -26.2
    # Option A: align without left padding if possible
    # if pad_l = 0, W = 2 * (scaled_snout_x + 26.2)
    min_W = 2 * (scaled_snout_x + 26.2)
    
    if min_W >= new_w:
        W = int(math.ceil(min_W))
        pad_l = 0
    else:
        # We must add left padding if the hat sticks out too far right!
        # If new_w > min_W, we use W = new_w.
        # Then pad_l = W/2 - 26.2 - scaled_snout_x
        W = new_w
        pad_l = int(math.ceil(W/2.0 - 26.2 - scaled_snout_x))
        if pad_l < 0: 
            # Means new_w requires overall shift. So W must be larger!
            # Let W = new_w + 2*abs(pad_l).
            # This balances the equation.
            # pad_l - W/2 = -26.2 - scaled_snout_x  => let C = 26.2 + scaled_snout_x
            # We want W/2 - pad_l = C
            # If pad_l = 0, W = 2C. If 2C < new_w, then W must be at least new_w.
            # So pad_l + new_w + pad_r = W.
            # Let pad_r = 0. W = pad_l + new_w.
            # (pad_l + new_w)/2 - pad_l = C
            # new_w/2 - pad_l/2 = C => pad_l = new_w - 2C
            W = new_w + (new_w - 2 * (scaled_snout_x + 26.2))
            pad_l = int(W - new_w)
            
    # wait, easiest vector approach:
    # We have an image new_w x 775. Snout is at scaled_snout_x.
    # Target center is bounded.
    # Center X must be at `scaled_snout_x + 26.2` from the left of the image.
    target_cx = scaled_snout_x + 26.2
    # Left pad must be enough so that target_cx is the physical center.
    half_w = max(target_cx, new_w - target_cx)
    W = int(math.ceil(half_w * 2))
    pad_l = int(math.ceil(half_w - target_cx))
    
    final = Image.new("RGBA", (W, target_h), (0, 0, 0, 0))
    final.paste(new_img, (pad_l, 0), new_img)
    final.save("assets/mole_dizzy.png", "PNG")
    print(f"Canvas size: {W} x {target_h}")
    print(f"Snout relative center: {(pad_l + scaled_snout_x) - W/2.0}")
    
try:
    fix_perfect()
except Exception as e:
    print(e)
