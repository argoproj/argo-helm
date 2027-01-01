#!/usr/bin/env bash
## Reference: https://github.com/norwoodj/helm-docs
set -eux
REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
echo "$REPO_ROOT"

echo "Running Helm-Docs"
if command -v docker >/dev/null; then
    docker run \
        -v "$REPO_ROOT:/helm-docs" \
        -u "$(id -u)" \
        jnorwood/helm-docs:v1.9.1
    exit
fi

# No docker (e.g. the Renovate image): run the same release as a binary.
# Checksums from https://github.com/norwoodj/helm-docs/releases/download/v1.9.1/checksums.txt
case "$(uname -m)" in
    x86_64) ARCH=x86_64; SHA256=61a3e7f3a83c9fce145bcf410b47e2f90d24ead698e1e5d61a8bbe56e0ae08a4 ;;
    aarch64|arm64) ARCH=arm64; SHA256=a2d3e55d8d5006042f3c4601569c4d7e985a272c527f853420ebbebfa6c60b5c ;;
    *) echo "unsupported architecture: $(uname -m)" >&2; exit 1 ;;
esac
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
curl -fsSL -o "$TMP/helm-docs.tar.gz" \
    "https://github.com/norwoodj/helm-docs/releases/download/v1.9.1/helm-docs_1.9.1_Linux_${ARCH}.tar.gz"
echo "$SHA256  $TMP/helm-docs.tar.gz" | sha256sum -c -
tar -xzf "$TMP/helm-docs.tar.gz" -C "$TMP" helm-docs
"$TMP/helm-docs" --chart-search-root "$REPO_ROOT"
