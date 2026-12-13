"""Bundle the standalone builds and project into distributable archives."""

from pathlib import Path
import tarfile
import zipfile
import sys

root = Path(__file__).resolve().parents[1]
game = root / "Ashbell"
tools = root / "Forge"
exports = root / ".cache"


def resources():
    for f in sorted((game / "licenses").glob("*.txt")):
        yield f
    for f in sorted((game / "fonts").glob("*-license.txt")):
        yield f


def windows():
    path = root / "Ashbell-Windows.zip"
    with zipfile.ZipFile(path, "w", zipfile.ZIP_DEFLATED, compresslevel=8) as out:
        for name in ["Ashbell.exe", "Ashbell.pck"]:
            out.write(exports / "windows" / name, "Ashbell/" + name)
        out.write(game / "Путеводитель.txt", "Ashbell/Путеводитель.txt")
        for f in resources():
            out.write(f, "Ashbell/Licenses/" + f.name)
    return path


def linux():
    path = root / "Ashbell-Linux.tar.xz"
    with tarfile.open(path, "w:xz", preset=6) as out:
        out.add(exports / "linux" / "Ashbell.x86_64", arcname="Ashbell/Ashbell.x86_64")
        out.add(game / "Путеводитель.txt", arcname="Ashbell/Путеводитель.txt")
        for f in resources():
            out.add(f, arcname="Ashbell/Licenses/" + f.name)
    return path


def source():
    path = root / "Ashbell-Source.zip"
    with zipfile.ZipFile(path, "w", zipfile.ZIP_DEFLATED, compresslevel=8) as out:
        for d in (game, tools):
            for f in sorted(d.rglob("*")):
                if f.is_file() and not any(p in f.parts for p in (".godot", "__pycache__", ".ruff_cache")):
                    out.write(f, f.relative_to(root))
        out.write(root / "README.md", "README.md")
    return path


if __name__ == "__main__":
    choices = {"Windows": windows, "Linux": linux, "Source": source}
    for key in sys.argv[1:] or list(choices):
        path = choices[key]()
        print(path.name, path.stat().st_size, flush=True)
