#!/usr/bin/env bash
# Pin nix/packages/t3code-bin.json to the latest T3 Code release
set -euo pipefail

file=nix/packages/t3code-bin.json
repo=https://github.com/pingdotgg/t3code

tag=$(curl -fsSLI -o /dev/null -w '%{url_effective}' "$repo/releases/latest")
version=${tag##*/v}
base=$repo/releases/download/v$version

# Upstream publishes the checksums its own installers verify against
cli=$(curl -fsSL "$base/SHA256SUMS" | awk -v a="t3-$version-linux-x64.tar.gz" '$2 == a || $2 == "*" a { print $1 }')
desktop=$(curl -fsSL "$base/latest-linux.yml" | awk '/^sha512:/ { print $2 }')

[[ -n $cli && -n $desktop ]] || {
    echo "missing checksums for v$version" >&2
    exit 1
}

cli=$(nix hash convert --hash-algo sha256 --to sri "$cli")

jq -n --arg version "$version" --arg cli "$cli" --arg desktop "sha512-$desktop" \
    '{$version, $cli, $desktop}' >"$file"

echo "t3code-bin: v$version"
