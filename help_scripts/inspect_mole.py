from PIL import Image

img = Image.open('assets/mole.png').convert('RGBA')
width, height = img.size
x = width // 2

print("Scanning center column for hat boundary...")
for y in range(int(height * 0.4)):
    r, g, b, a = img.getpixel((x, y))
    # Look for brown fur colors
    if r > 50 and r < 140 and g > 40 and g < 100 and b > 30 and b < 80 and a > 200:
        print(f"Fur starts at Y = {y} (Color: {r}, {g}, {b})")
        break
