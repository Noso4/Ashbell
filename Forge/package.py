"""Create four independent ZIP builds and include them in Ashbell-Source.zip.

Run from an exported project: python Forge/package.py
Or repack just one build: python Forge/package.py Linux
Source by itself needs all four ZIPs ready in Builds/. No editor cache, temporary
export, keystore or credentials should be included in the source archive.
"""

import argparse
import hashlib
from pathlib import Path
from zipfile import ZIP_DEFLATED, ZIP_LZMA, ZIP_STORED, ZipFile, ZipInfo

ROOT = Path(__file__).resolve().parents[1]
GAME = ROOT / "Ashbell"
WORK = ROOT / ".cache"
BUILDS = ROOT / "Builds"
PLATFORMS = {
    "Windows": ["windows/Ashbell.exe", "windows/Ashbell.pck"],
    "Linux": ["linux/Ashbell.x86_64"],
    "Android": ["android/Ashbell.apk"],
    "Web": ["Ashbell-Web.html"],
}


def source_files():
    for name in ("README.md", ".gitignore", ".gitattributes"):
        yield ROOT / name
    for directory in (GAME, ROOT / "Forge"):
        for file in sorted(directory.rglob("*")):
            local = file.relative_to(ROOT)
            if any(
                part.startswith(".") or part == "__pycache__" for part in local.parts
            ):
                continue
            if file.is_symlink() or not file.is_file():
                continue
            if file.name == "export_credentials.cfg" or file.suffix.lower() in {
                ".pfx",
                ".p12",
                ".jks",
                ".keystore",
                ".key",
                ".apk",
                ".aab",
                ".zip",
                ".bak",
                ".tmp",
            }:
                continue
            yield file


def verified(path):
    with ZipFile(path) as archive:
        bad = archive.testzip()
        if bad is not None:
            raise ValueError(f"CRC error in {path}: {bad}")
    return path


def hash_file(path):
    with path.open("rb") as stream:
        return hashlib.file_digest(stream, "sha256").hexdigest()


def as_build(system):
    return BUILDS / f"Ashbell-{system}.zip"


def make_build(system, compact_linux=False):
    files = [WORK / name for name in PLATFORMS[system]]
    for file in files:
        if not file.is_file():
            raise SystemExit(f"No {file}. See the export steps in README.md.")
    out = as_build(system)
    tmp = out.with_suffix(".partial")
    with ZipFile(tmp, "w", ZIP_DEFLATED, compresslevel=9) as archive:
        for file in files:
            entry = "Ashbell/" + file.name
            if system == "Linux":
                info = ZipInfo.from_file(file, entry)
                info.create_system = 3
                info.external_attr = 0o100755 << 16
                # Optional only. The regular release remains compatible with
                # Info-ZIP. A compact Linux build needs Python 3 or 7-Zip.
                method = ZIP_LZMA if compact_linux else ZIP_DEFLATED
                archive.writestr(
                    info, file.read_bytes(), compress_type=method, compresslevel=9
                )
            else:
                archive.write(file, entry)
        archive.write(GAME / "Путеводитель.txt", "Ashbell/Путеводитель.txt")
        for directory in ("licenses", "fonts"):
            for file in sorted((GAME / directory).glob("*.txt")):
                archive.write(file, "Ashbell/Licenses/" + file.name)
    verified(tmp).replace(out)
    return out


def make_source():
    packages = [as_build(name) for name in PLATFORMS]
    for file in packages:
        if not file.exists():
            raise SystemExit(f"Missing {file.name}. Build all four platforms first.")
        verified(file)
    manifest = BUILDS / "SHA256SUMS.txt"
    manifest.write_text(
        "".join(f"{hash_file(file)}  {file.name}\n" for file in packages),
        encoding="ascii",
        newline="\n",
    )
    out = ROOT / "Ashbell-Source.zip"
    tmp = out.with_suffix(".partial")
    with ZipFile(tmp, "w", ZIP_DEFLATED, compresslevel=9) as archive:
        for file in source_files():
            archive.write(file, file.relative_to(ROOT))
        archive.write(manifest, manifest.relative_to(ROOT))
        for file in packages:
            archive.write(file, file.relative_to(ROOT), compress_type=ZIP_STORED)
    verified(tmp).replace(out)
    return out


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--compact-linux",
        action="store_true",
        help="Use ZIP-LZMA for Ashbell.x86_64 only (extract using Python 3 or 7-Zip).",
    )
    choices = [*PLATFORMS, "Source"]
    parser.add_argument("targets", nargs="*", metavar="TARGET", help=", ".join(choices))
    args = parser.parse_args()
    targets = args.targets or choices
    unknown = set(targets).difference(choices)
    if unknown:
        parser.error("Unknown targets: " + ", ".join(sorted(unknown)))
    BUILDS.mkdir(exist_ok=True)
    for target in choices:
        if target in targets:
            path = (
                make_source()
                if target == "Source"
                else make_build(target, args.compact_linux)
            )
            print(f"{path.name}: {path.stat().st_size:,} bytes", flush=True)


if __name__ == "__main__":
    main()
