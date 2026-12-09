"""يولّد أيقونة البرنامج (png + ico) من لوجو المحل.

الاستخدام:
    python tool/make_icon.py

المصدر: assets/icon/logo_source.jpg
الناتج:
    assets/icon/app_icon.png                 (256x256 للرأس داخل البرنامج)
    windows/runner/resources/app_icon.ico    (كل المقاسات اللي ويندوز محتاجها)

المقاسات في الـ ico: 16, 20, 24, 32, 40, 48, 64, 128 بنفس ترتيب
ويندوز (taskbar و Explorer وخصائص الملف). الخلفية البيضاء حول الدائرة
بتتشال علشان الأيقونة تبان نضيفة على أي خلفية.
"""

from collections import deque
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
SOURCE = ROOT / "assets" / "icon" / "logo_source.jpg"
PNG_OUT = ROOT / "assets" / "icon" / "app_icon.png"
ICO_OUT = ROOT / "windows" / "runner" / "resources" / "app_icon.ico"
SIZES = [(16, 16), (20, 20), (24, 24), (32, 32), (40, 40), (48, 48), (64, 64), (128, 128)]


def drop_white_corners(image: Image.Image) -> Image.Image:
    """يخلّي البياض اللي حوالين الدائرة شفاف من غير ما يلمس أي بياض جوه اللوجو."""
    image = image.convert("RGBA")
    width, height = image.size
    pixels = image.load()

    def near_white(pixel) -> bool:
        red, green, blue, _ = pixel
        return red >= 240 and green >= 240 and blue >= 240

    queue = deque()
    seen = set()
    for corner in ((0, 0), (width - 1, 0), (0, height - 1), (width - 1, height - 1)):
        if near_white(pixels[corner]):
            queue.append(corner)
            seen.add(corner)
    while queue:
        x, y = queue.popleft()
        pixels[x, y] = (255, 255, 255, 0)
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            neighbour = (x + dx, y + dy)
            nx, ny = neighbour
            if 0 <= nx < width and 0 <= ny < height and neighbour not in seen:
                if near_white(pixels[neighbour]):
                    seen.add(neighbour)
                    queue.append(neighbour)
    return image


def main() -> None:
    master = drop_white_corners(Image.open(SOURCE)).resize((1024, 1024), Image.LANCZOS)
    master.resize((256, 256), Image.LANCZOS).save(PNG_OUT, optimize=True)
    master.save(ICO_OUT, sizes=SIZES)
    print(f"wrote {PNG_OUT.relative_to(ROOT)}")
    print(f"wrote {ICO_OUT.relative_to(ROOT)} ({ICO_OUT.stat().st_size} bytes)")


if __name__ == "__main__":
    main()
