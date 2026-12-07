#!/usr/bin/env bash
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
name=TotalRP3-NameInRoll
version="$(sed -n 's/^## Version: //p' "$root/$name.toc" | tr -d '\r')"
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]

if [[ "${GITHUB_REF_TYPE:-}" == tag && "${GITHUB_REF_NAME:-}" != "v$version" ]]; then
    echo "Expected tag v$version to match $name.toc" >&2
    exit 1
fi

mkdir -p "${1:-$root/dist}"
out="$(cd "${1:-$root/dist}" && pwd)/$name-v$version.zip"
stage="$(mktemp -d)"
trap 'rm -rf "$stage"' EXIT

mkdir "$stage/$name"
cp "$root/$name.lua" "$root/$name.toc" "$root/LICENSE" "$stage/$name/"
(cd "$stage" && zip -q "$name.zip" "$name/$name.lua" "$name/$name.toc" "$name/LICENSE")
unzip -tq "$stage/$name.zip"
mv "$stage/$name.zip" "$out"
printf 'Built %s\n' "$out"
