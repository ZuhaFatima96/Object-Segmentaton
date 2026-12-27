import os
import json
import numpy as np
from PIL import Image, ImageDraw

WIDTH, HEIGHT = 128, 128
R_RANGE = (160, 255)
G_RANGE = (150, 255)
B_RANGE = (120, 230)

os.makedirs("data", exist_ok=True)


def create_rice_grain_image(path="data/input_rice.png"):
    if os.path.exists(path):
        return np.array(Image.open(path).convert("RGB").resize((WIDTH, HEIGHT)), dtype=np.uint8)

    yy, xx = np.mgrid[:HEIGHT, :WIDTH]
    img = np.full((HEIGHT, WIDTH, 3), [28, 42, 68], dtype=np.uint8)  # Uniform dark tray

    grains = [
        (28, 28, 11, 4.5, 25), (75, 26, 12, 4.5, -15), (104, 52, 10, 4.5, 70),
        (34, 74, 11, 4.5, -35), (72, 82, 12, 5.0, 10), (100, 104, 11, 4.5, -55),
    ]
    for cx, cy, rx, ry, ang in grains:
        rad = np.deg2rad(ang)
        u = (xx - cx) * np.cos(rad) + (yy - cy) * np.sin(rad)
        v = -(xx - cx) * np.sin(rad) + (yy - cy) * np.cos(rad)
        mask = ((u / rx) ** 2 + (v / ry) ** 2) <= 1.0
        img[mask] = [238, 225, 185]

    # Add isolated 1-pixel noise specks to demonstrate morphological filtering
    for nx, ny in [(12, 110), (55, 50), (115, 18), (16, 52), (88, 58)]:
        img[ny, nx] = [230, 220, 180]

    Image.fromarray(img).save(path)
    return img


def write_rgb_hex(img, hex_path):
    with open(hex_path, "w") as f:
        for y in range(HEIGHT):
            for x in range(WIDTH):
                r, g, b = img[y, x]
                f.write(f"{r:02x}{g:02x}{b:02x}\n")


def write_gray_hex(img, hex_path):
    with open(hex_path, "w") as f:
        for y in range(HEIGHT):
            for x in range(WIDTH):
                f.write(f"{int(img[y, x]):02x}\n")


def rgb_segment(rgb):
    r, g, b = rgb[:, :, 0], rgb[:, :, 1], rgb[:, :, 2]
    mask = (
        (r >= R_RANGE[0]) & (r <= R_RANGE[1]) &
        (g >= G_RANGE[0]) & (g <= G_RANGE[1]) &
        (b >= B_RANGE[0]) & (b <= B_RANGE[1])
    )
    return np.where(mask, 255, 0).astype(np.uint8)


def morph_3x3(img, mode="erode"):
    padded = np.pad(img, ((1, 1), (1, 1)), mode="constant", constant_values=0)
    w = np.lib.stride_tricks.sliding_window_view(padded, (3, 3))
    return (np.min(w, axis=(2, 3)) if mode == "erode" else np.max(w, axis=(2, 3))).astype(np.uint8)


def detect_objects_and_bboxes(binary_img):
    labels = np.zeros_like(binary_img, dtype=np.int32)
    bboxes = []
    cur_id = 0
    for y in range(HEIGHT):
        for x in range(WIDTH):
            if binary_img[y, x] == 255 and labels[y, x] == 0:
                cur_id += 1
                stack = [(y, x)]
                labels[y, x] = cur_id
                xmin = xmax = x
                ymin = ymax = y
                while stack:
                    cy, cx = stack.pop()
                    xmin, xmax = min(xmin, cx), max(xmax, cx)
                    ymin, ymax = min(ymin, cy), max(ymax, cy)
                    for dy, dx in [(-1, 0), (1, 0), (0, -1), (0, 1)]:
                        ny, nx = cy + dy, cx + dx
                        if 0 <= ny < HEIGHT and 0 <= nx < WIDTH:
                            if binary_img[ny, nx] == 255 and labels[ny, nx] == 0:
                                labels[ny, nx] = cur_id
                                stack.append((ny, nx))
                bboxes.append({"id": cur_id, "xmin": xmin, "ymin": ymin, "xmax": xmax, "ymax": ymax})
    return labels, bboxes


if __name__ == "__main__":
    rgb = create_rice_grain_image()
    write_rgb_hex(rgb, "data/input_rice.hex")

    seg_bin = rgb_segment(rgb)
    eroded = morph_3x3(seg_bin, "erode")
    dilated = morph_3x3(eroded, "dilate")
    _, bboxes = detect_objects_and_bboxes(dilated)

    Image.fromarray(seg_bin).save("data/py_seg_bin.png")
    Image.fromarray(eroded).save("data/py_erode.png")
    Image.fromarray(dilated).save("data/py_dilate.png")
    write_gray_hex(dilated, "data/py_final_mask.hex")

    with open("data/py_bboxes.json", "w") as f:
        json.dump({"count": len(bboxes), "bboxes": bboxes}, f, indent=2)

    print(f"Detected {len(bboxes)} rice grains:")
    for bb in bboxes:
        print(f"  Grain #{bb['id']}: ({bb['xmin']}, {bb['ymin']}) to ({bb['xmax']}, {bb['ymax']})")
