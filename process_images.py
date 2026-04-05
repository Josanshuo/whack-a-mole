from PIL import Image
import sys

def process_image(in_path, out_path, is_background=False):
    # Open image and convert to RGBA
    img = Image.open(in_path).convert("RGBA")
    datas = img.getdata()

    new_data = []
    
    if is_background:
        img.save(out_path, "PNG")
        return

    # Chroma-key logic
    for item in datas:
        r, g, b, a = item
        # More robust green screen removal
        if g > r + 30 and g > b + 30 and g > 120:
            # Check edge pixels to soften? Nah, just hard threshold.
            new_data.append((255, 255, 255, 0))
        else:
            new_data.append((r, g, b, a))

    img.putdata(new_data)
    
    # Crop to bounding box to fix the scale issue!
    bbox = img.getbbox()
    if bbox:
        img = img.crop(bbox)
        
    img.save(out_path, "PNG")

if __name__ == "__main__":
    mole_path = sys.argv[1]
    hole_path = sys.argv[2]
    process_image(mole_path, "assets/mole.png")
    process_image(hole_path, "assets/hole.png")
    process_image("assets/background.jpg", "assets/background.png", True)
    print("Processed successfully!")
