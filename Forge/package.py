"""Stage the standalone game files and their SHA-256 manifest for Releases.

    python Forge/package.py Release

Legacy ZIP output for offline distribution is optional. Pass a platform name for
one archive, or "Windows Linux Android Web Source" to bundle all four.
No editor cache, temporary export, keystore or credentials are included.
"""

import argparse
import hashlib
from pathlib import Path
from shutil import copyfile
from zipfile import ZIP_DEFLATED, ZIP_LZMA, ZIP_STORED, ZipFile, ZipInfo

ROOT = Path(__file__).resolve().parents[1]
GAME = ROOT / "Ashbell"
WORK = ROOT / ".cache"
BUILDS = ROOT / "Builds"
PLATFORMS = {
    "Windows": "windows/Ashbell.exe",
    "Linux": "linux/Ashbell.x86_64",
    "Android": "android/Ashbell.apk",
    "Web": "Ashbell-Web.html",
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


def standalone(system):
    game = WORK / PLATFORMS[system]
    if not game.is_file() or not game.stat().st_size:
        raise SystemExit(f"Missing {game}. See the export steps in README.md.")
    if system in {"Windows", "Linux"}:
        # Do not distribute an old split export without its companion PCK.
        with game.open("rb") as stream:
            stream.seek(-4, 2)
            if stream.read(4) != b"GDPC":
                raise SystemExit(f"Re-export {system} with Embed PCK enabled.")
    return game


def make_release():
    assets = [standalone(name) for name in PLATFORMS]
    out = BUILDS / "Release"
    out.mkdir(exist_ok=True)
    manifest = out / "SHA256SUMS.txt"
    manifest.unlink(missing_ok=True)
    lines = []
    for src in assets:
        dest = out / src.name
        tmp = dest.with_suffix(dest.suffix + ".partial")
        copyfile(src, tmp)
        checksum = hash_file(tmp)
        if checksum != hash_file(src):
            raise OSError(f"Copy failed for {src.name}")
        if src.suffix == ".x86_64":
            tmp.chmod(0o755)
        tmp.replace(dest)
        lines.append(f"{checksum}  {dest.name}\n")
        print(f"{dest.name}: {dest.stat().st_size:,} bytes", flush=True)
    manifest.write_text("".join(lines), encoding="ascii", newline="\n")
    return manifest


def as_build(system):
    return BUILDS / f"Ashbell-{system}.zip"


def make_build(system, compact_linux=False):
    game = standalone(system)
    out = as_build(system)
    tmp = out.with_suffix(".partial")
    with ZipFile(tmp, "w", ZIP_DEFLATED, compresslevel=9) as archive:
        entry = "Ashbell/" + game.name
        if system == "Linux":
            info = ZipInfo.from_file(game, entry)
            info.create_system = 3
            info.external_attr = 0o100755 << 16
            # A compact Linux archive needs Python 3 or 7-Zip.
            method = ZIP_LZMA if compact_linux else ZIP_DEFLATED
            archive.writestr(
                info, game.read_bytes(), compress_type=method, compresslevel=9
            )
        else:
            archive.write(game, entry)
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
    choices = [*PLATFORMS, "Source", "Release"]
    parser.add_argument("targets", nargs="*", metavar="TARGET", help=", ".join(choices))
    args = parser.parse_args()
    targets = args.targets or (
        [*PLATFORMS, "Source"] if args.compact_linux else ["Release"]
    )
    unknown = set(targets).difference(choices)
    if unknown:
        parser.error("Unknown targets: " + ", ".join(sorted(unknown)))
    BUILDS.mkdir(exist_ok=True)
    for target in choices:
        if target not in targets:
            continue
        if target == "Release":
            path = make_release()
        elif target == "Source":
            path = make_source()
        else:
            path = make_build(target, args.compact_linux)
        print(f"{path.name}: {path.stat().st_size:,} bytes", flush=True)


if __name__ == "__main__":
    main()
