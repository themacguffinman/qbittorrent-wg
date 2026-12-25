#!/usr/bin/env bash
# Downloads s6-overlay S6_OVERLAY_VERSION for TARGETPLATFORM, verifies it against S6_OVERLAY_SHA256 and unpacks it into $1
set -euo pipefail

dest=${1:?usage: install_s6.sh <dest>}
declare -A arch=(
	["amd64"]="x86_64"
	["arm64"]="aarch64"
	["arm/v7"]="arm"
	["arm/v6"]="armhf"
)
# <name>:<sha256>,... from versions.env, since checksums from the release itself could be replaced along with the files
declare -A sha256
for entry in ${S6_OVERLAY_SHA256//,/ }; do
	sha256[${entry%%:*}]=${entry#*:}
done

mkdir -p "$dest"
cd "$(mktemp -d)"
for name in noarch "${arch[${TARGETPLATFORM#linux/}]}"; do
	file=s6-overlay-$name.tar.xz
	url=https://github.com/just-containers/s6-overlay/releases/download/v$S6_OVERLAY_VERSION/$file
	curl -fsSL --retry 5 --retry-all-errors -o "$file" "$url"
	sha256sum -c - <<<"${sha256[$name]:?not in S6_OVERLAY_SHA256}  $file"
	tar -C "$dest" -Jxpf "$file"
done
