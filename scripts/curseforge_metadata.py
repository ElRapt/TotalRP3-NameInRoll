#!/usr/bin/env python3
"""Build CurseForge upload metadata from the already-tested release ZIP."""

import json
import os
from pathlib import Path
import re
import subprocess
import sys
import zipfile


ADDON = "TotalRP3-NameInRoll"


def read_toc(package):
    with zipfile.ZipFile(package) as archive:
        toc = archive.read(f"{ADDON}/{ADDON}.toc").decode("utf-8-sig")
    version = re.findall(r"^## Version:\s*([0-9]+\.[0-9]+\.[0-9]+)[^\S\r\n]*\r?$", toc, re.M)
    interface = re.findall(r"^## Interface:\s*(\d{6})[^\S\r\n]*\r?$", toc, re.M)
    if len(version) != 1 or len(interface) != 1:
        raise ValueError("Expected one addon version and one six-digit Retail interface value")
    if package.name != f"{ADDON}-v{version[0]}.zip":
        raise ValueError("ZIP name must match the packaged TOC version")
    interface = interface[0]
    game_version = ".".join(str(int(interface[i : i + 2])) for i in (0, 2, 4))
    return version[0], game_version


def tag_notes(version):
    if os.environ.get("GITHUB_REF_TYPE") != "tag":
        return ""
    tag = f"v{version}"
    if os.environ.get("GITHUB_REF_NAME") != tag:
        raise ValueError(f"Expected tag {tag} to match the packaged TOC")
    ref = f"refs/tags/{tag}"
    kind = subprocess.check_output(["git", "cat-file", "-t", ref], text=True).strip()
    if kind != "tag":
        return ""
    return subprocess.check_output(
        ["git", "for-each-ref", "--format=%(contents:subject)%0a%0a%(contents:body)", ref],
        text=True,
    ).strip()


def metadata_for(package):
    version, game_version = read_toc(package)
    return {
        "displayName": f"{ADDON} v{version}",
        "changelog": tag_notes(version) or f"Version {version} for WoW Retail {game_version}.",
        "changelogType": "markdown",
        "gameVersionNames": [game_version],
        "releaseType": "release",
        "relations": {
            "projects": [{"slug": "total-rp-3", "projectID": "75973", "type": "requiredDependency"}]
        },
    }


if __name__ == "__main__":
    try:
        json.dump(metadata_for(Path(sys.argv[1])), sys.stdout, ensure_ascii=False)
        print()
    except (ValueError, KeyError, OSError, zipfile.BadZipFile, subprocess.CalledProcessError) as error:
        sys.exit(f"Could not prepare CurseForge metadata: {error}")
