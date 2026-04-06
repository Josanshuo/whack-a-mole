import os
from PIL import Image
import sys

def remove_green(input_path, output_path):
    try:
        img = Image.open(input_path).convert("RGBA")
        width, height = img.size
        pixels = img.load()
        
        min_x, min_y, max_x, max_y = width, height, 0, 0
        
        for y in range(height):
            for x in range(width):
                r, g, b, a = pixels[x, y]
                # Identify green background
                if g > 150 and r < 120 and b < 120:
                    pixels[x, y] = (0, 0, 0, 0)
                else:
                    if a > 0:
                        min_x = min(min_x, x)
                        max_x = max(max_x, x)
                        min_y = min(min_y, y)
                        max_y = max(max_y, y)
        
        if max_x >= min_x and max_y >= min_y:
            cropped = img.crop((min_x, min_y, max_x + 1, max_y + 1))
            cropped.save(output_path, "PNG")
            print(f"Successfully processed and saved dizzy mole to {output_path} (Size: {cropped.size})")
        else:
            print("Failed to find non-green pixels")
    except Exception as e:
        print("Failed: " + str(e))

if __name__ == "__main__":
    if len(sys.argv) > 2:
        remove_green(sys.argv[1], sys.argv[2])
    else:
        print("Missing args")
