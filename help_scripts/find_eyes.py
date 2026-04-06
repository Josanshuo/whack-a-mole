from PIL import Image

img = Image.open('assets/mole.png').convert('RGBA')
width, height = img.size
pixels = img.load()

left_eye = []
right_eye = []

for y in range(150, 400):
    for x in range(50, width // 2):
        if pixels[x, y][0] > 240 and pixels[x, y][1] > 240 and pixels[x, y][2] > 240:
            left_eye.append((x, y))
    for x in range(width // 2, width - 50):
        if pixels[x, y][0] > 240 and pixels[x, y][1] > 240 and pixels[x, y][2] > 240:
            right_eye.append((x, y))

if left_eye:
    lx = sum(p[0] for p in left_eye) / len(left_eye)
    ly = sum(p[1] for p in left_eye) / len(left_eye)
    print(f"Left eye center: ({lx}, {ly})")

if right_eye:
    rx = sum(p[0] for p in right_eye) / len(right_eye)
    ry = sum(p[1] for p in right_eye) / len(right_eye)
    print(f"Right eye center: ({rx}, {ry})")
