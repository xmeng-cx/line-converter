#!/usr/bin/env bash
set -euo pipefail
[[ $EUID -eq 0 ]] || { echo '请以 root 运行'; exit 1; }
command -v curl >/dev/null || { apt-get update; apt-get install -y curl ca-certificates; }
detect_china_ip() {
    local country
    country="${LINE_COUNTRY_CODE:-}"
    if [[ -z "$country" ]]; then
        country="$(curl -fsS --max-time 5 https://api.country.is 2>/dev/null | sed -n 's/.*"country"[[:space:]]*:[[:space:]]*"\([A-Za-z][A-Za-z]\)".*/\1/p' || true)"
    fi
    if [[ -z "$country" ]]; then
        country="$(curl -fsS --max-time 5 https://ipapi.co/country/ 2>/dev/null || true)"
    fi
    [[ "${country^^}" == CN ]]
}
case "${LINE_GITHUB_PROXY:-auto}" in
    1|0) ;;
    auto) if detect_china_ip; then LINE_GITHUB_PROXY=1; else LINE_GITHUB_PROXY=0; fi ;;
    *) echo 'LINE_GITHUB_PROXY 仅支持 auto、1、0' >&2; exit 1 ;;
esac
export LINE_GITHUB_PROXY
github_url() {
    if [[ "$LINE_GITHUB_PROXY" == 1 ]]; then printf 'https://gh.xmeng.eu.org/%s' "$1"; else printf '%s' "$1"; fi
}
WORK_DIR=$(mktemp -d)
trap 'rm -rf "$WORK_DIR"' EXIT
curl --fail --location --retry 3 "$(github_url https://github.com/xmeng-cx/line-converter/archive/refs/heads/main.tar.gz)" -o "$WORK_DIR/source.tar.gz"
mkdir "$WORK_DIR/source"
tar -xzf "$WORK_DIR/source.tar.gz" -C "$WORK_DIR/source" --strip-components=1
bash "$WORK_DIR/source/install.sh"
