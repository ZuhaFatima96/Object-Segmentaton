import json
import numpy as np
from PIL import Image

WIDTH, HEIGHT = 128, 128


def load_hex_mask(path):
    with open(path, "r") as f:
        vals = [int(line.strip(), 16) for line in f if line.strip()]
    assert len(vals) == WIDTH * HEIGHT, f"Expected {WIDTH*HEIGHT} pixels, got {len(vals)}"
    return np.array(vals, dtype=np.uint8).reshape((HEIGHT, WIDTH))


if __name__ == "__main__":
    py_mask = load_hex_mask("data/py_final_mask.hex")
    rtl_mask = load_hex_mask("data/rtl_final_mask.hex")

    diff = np.abs(py_mask.astype(np.int32) - rtl_mask.astype(np.int32)).astype(np.uint8)
    exact_match = np.mean(diff == 0) * 100.0
    print(f"Binary Mask Exact Match (Full 128x128): {exact_match:.2f}%")
    Image.fromarray(np.hstack([py_mask, rtl_mask, diff])).save("data/p2_comparison.png")

    with open("data/py_bboxes.json") as f:
        py_data = json.load(f)
    with open("data/rtl_bboxes.txt") as f:
        lines = [l.strip() for l in f if l.strip()]
    rtl_count = int(lines[0])
    print(f"Object Count -> Python: {py_data['count']} | RTL: {rtl_count}")
