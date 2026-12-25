#!/usr/bin/env python3
"""Measure reproducible NOOP compiler output. Dry run by default. Run from app/ when builds have stopped."""

import argparse
import plistlib
import shutil
import subprocess
from pathlib import Path


DERIVED = ("verify/derived/mac", "verify/derived/ios", "build/release", "all-platforms-441/dd")
PRODUCTS = ("Build", "Index.noindex", "ModuleCache.noindex", "CompilationCache.noindex",
            "SDKExplicitPrecompiledModules", "SDKStatCaches.noindex")
PACKAGES = ("WhoopStore", "StrandAnalytics", "StrandImport")


def folders(app, cache):
    """Only direct product folders of recognized NOOP builds. Ignore unmarked and redirected trees."""
    for name in DERIVED:
        root = cache / name
        marker = root / "info.plist"
        if marker.resolve() != marker or not marker.is_file():
            continue
        if plistlib.loads(marker.read_bytes()).get("WorkspacePath") != str(app / "Strand.xcodeproj"):
            continue
        for product in PRODUCTS:
            path = root / product
            if path.resolve() == path and path.is_dir() and not path.is_mount():
                yield path

    for name in PACKAGES:
        root = app / "Packages" / name / ".build"
        marker = root / "CACHEDIR.TAG"
        if marker.resolve() != marker or not marker.is_file():
            continue
        if not marker.read_bytes().startswith(b"Signature: 8a477f597d28d172789f06886806bc55"):
            continue
        path = root / "out"
        if path.resolve() == path and (path / "Intermediates.noindex").is_dir() and not path.is_mount():
            yield path


def ensure_idle():
    # Ignore long-lived build services. A running build command or test runner owns its files.
    for runner in ("xcodebuild", "swift-build", "swift-test", "xctest", "swift-frontend", "swiftc"):
        result = subprocess.run(["pgrep", "-x", runner], stdout=subprocess.DEVNULL)
        if result.returncode != 1:
            raise SystemExit(f"Cannot confirm {runner} is idle. Leave build folders in place.")


def clean(app, cache, apply):
    if apply:
        ensure_idle()
    paths = list(folders(app, cache))
    kib = 0
    for path in paths:
        size = int(subprocess.check_output(["du", "-sk", path]).split()[0])
        base = cache if cache in path.parents else app
        print(f"{size:>10} KiB  {path.relative_to(base)}")
        kib += size
    if apply:
        ensure_idle()
        if paths != list(folders(app, cache)):
            raise SystemExit("Build folders changed. Run the preview again.")
        for path in paths:
            if path.resolve() != path or path.is_mount():
                raise SystemExit("A build path changed. Stopping.")
            shutil.rmtree(path)
        print(f"Removed {len(paths)} folders totaling {kib} KiB")
    else:
        print(f"Preview of {len(paths)} folders totaling {kib} KiB. No files removed.")
    return kib


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--apply", action="store_true", help="Remove only the compiler output listed in the preview")
    args = parser.parse_args()
    app = Path.cwd()
    if not ((app / "Strand/App/StrandApp.swift").is_file()
            and (app / "dist/tools/build-space.py").resolve() == Path(__file__).resolve()):
        raise SystemExit("Run from the NOOP app checkout with the linked handbook.")
    clean(app, Path.home() / "Library/Caches/noop-handbook", args.apply)
