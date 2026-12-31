import os
import re
import sys
from pathlib import Path

REFRESH_MS = 60000
ENTRY = "libraryroot.custom.css"
MATUGEN = "js/main/colors/matugen.js"

STRING = r'"(?:\\.|[^"\\])*"|\'(?:\\.|[^\'\\])*\''
COMMENT = re.compile(rf"({STRING})|/\*.*?\*/", re.S)
TOKEN = re.compile(rf"{STRING}|\\.|[()\[\]{{}};,]", re.S)
IMPORT = re.compile(r'(@import\s+url\(\s*["\']?)([^"\')]+)(["\']?\s*\))')


# ---- Parser ---- #
def strip_comments(css):
    return COMMENT.sub(lambda m: m.group(1) or "", css)


def split_selectors(prelude):
    parts, depth, start = [], 0, 0
    for m in TOKEN.finditer(prelude):
        if m.group() in "([":
            depth += 1
        elif m.group() in ")]":
            depth -= 1
        elif m.group() == "," and depth == 0:
            parts.append(prelude[start:m.start()])
            start = m.end()
    parts.append(prelude[start:])
    return parts


def parse(css, tokens, pos):
    items, depth, start = [], 0, pos
    for m in tokens:
        token = m.group()
        if token in "([":
            depth += 1
        elif token in ")]":
            depth -= 1
        elif depth:
            continue
        elif token == ";":
            items.append((css[start:m.end()], None))
            start = m.end()
        elif token == "{":
            body, end = parse(css, tokens, m.end())
            items.append((css[start:m.start()], body))
            start = end
        elif token == "}":
            items.append((css[start:m.start()], None))
            return items, m.end()
    items.append((css[start:], None))
    return items, len(css)


def lighten(items):
    out = []
    for text, body in items:
        if body is None:
            out.append(text)
            continue
        if ":has(" in text and not text.lstrip().startswith("@"):
            kept = [s for s in split_selectors(text) if ":has(" not in s]
            if not any(s.strip() for s in kept):
                continue
            text = ",".join(kept)
        out.append(f"{text}{{{lighten(body)}}}")
    return "".join(out)


# ---- Files ---- #
def write(path, text):
    if path.exists() and path.read_text() == text:
        return
    tmp = path.with_name(f".{path.name}.tmp")
    tmp.write_text(text)
    os.replace(tmp, path)
    print(f"steam-theme-lite: {path.name}")


def client(name):
    return re.sub(r"\.css$", ".client.css", name)


def relink(css, folder):
    def swap(m):
        target = folder / m.group(2)
        if target.is_file() and convert(target):
            return m.group(1) + client(m.group(2)) + m.group(3)
        return m.group(0)

    return IMPORT.sub(swap, css)


def convert(path):
    css = strip_comments(path.read_text())
    items, _ = parse(css, TOKEN.finditer(css), 0)
    light = relink(lighten(items), path.parent)
    if light == css:
        return False
    write(path.with_name(client(path.name)), light)
    return True


# ---- Theme ---- #
def main():
    theme = Path(sys.argv[1])
    entry = theme / ENTRY
    if not entry.is_file():
        return
    original = entry.read_text().replace(".client.css", ".css")
    write(entry, relink(original, theme))

    matugen = theme / MATUGEN
    if matugen.is_file():
        script = matugen.read_text()
        write(
            matugen,
            re.sub(
                r"(const REFRESH_MS = )\d+;",
                rf"\g<1>{REFRESH_MS};",
                script,
            ),
        )


main()
