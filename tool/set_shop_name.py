"""ينسخ اسم المحل من lib/branding.dart لعنوان نافذة ويندوز.

الاستخدام:
    python tool/set_shop_name.py

بيقرأ kShopName من lib/branding.dart ويكتبه في windows/runner/main.cpp
كـ escape (\\uXXXX) علشان الملف يفضل ASCII وميتأثرش بترميز الملفات،
وبيطبع الاسم اللي اتحدّث.

ملاحظة: خصائص الملف (windows/runner/Runner.rc) بتتحط بالإنجليزي
"Al Dar" علشان rc.exe على ويندوز بيشتغل بترميز ANSI وممكن يفشل مع العربي.
"""

import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
BRANDING = ROOT / "lib" / "branding.dart"
MAIN_CPP = ROOT / "windows" / "runner" / "main.cpp"


def read_shop_name() -> str:
    source = BRANDING.read_text(encoding="utf-8")
    match = re.search(r"kShopName\s*=\s*'([^']*)'", source)
    if not match:
        raise SystemExit("مش لاقي kShopName في lib/branding.dart")
    return match.group(1)


def to_wide_escape(text: str) -> str:
    units = text.encode("utf-16-le")
    escaped = []
    for index in range(0, len(units), 2):
        code = int.from_bytes(units[index:index + 2], "little")
        escaped.append("\\u%04X" % code)
    return "".join(escaped)


def main() -> None:
    name = read_shop_name()
    escaped = to_wide_escape(name)
    cpp = MAIN_CPP.read_text(encoding="utf-8")
    pattern = re.compile(r'window\.Create\(L"[^"]*", origin, size\)')
    if not pattern.search(cpp):
        raise SystemExit("مش لاقي window.Create في main.cpp")
    cpp = pattern.sub(lambda _match: 'window.Create(L"%s", origin, size)' % escaped, cpp)
    MAIN_CPP.write_text(cpp, encoding="utf-8")
    print("window title -> %s (%s)" % (name, escaped))


if __name__ == "__main__":
    main()
