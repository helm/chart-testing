#!/bin/sh
set -eu
umask 077

usage() {
    printf 'Usage: %s CHART_DIR | --archive CHART.tgz\n' "$0" >&2
    exit 2
}

case "$#:${1-}" in
    1:|1:--archive) usage ;;
    1:*) ;;
    2:--archive) [ -n "$2" ] || usage ;;
    *) usage ;;
esac

workdir=$(mktemp -d)
trap 'rm -rf -- "$workdir"' EXIT
trap 'exit 1' HUP INT TERM

if [ "$1" = --archive ]; then
    archive=$2
else
    helm package --destination "$workdir" -- "$1"
    set -- "$workdir"/*.tgz
    if [ "$#" -ne 1 ]; then
        printf 'Expected one packaged chart\n' >&2
        exit 1
    fi
    archive=$1
fi

case "$archive" in
    /*) ;;
    *) archive=$PWD/$archive ;;
esac
case "$archive" in
    *.tgz) test -f "$archive" ;;
    *) printf 'Expected a packaged Helm chart (.tgz)\n' >&2; exit 2 ;;
esac

# Gitleaks may skip .tgz files. Give the scanner the same bytes as .tar.gz.
cp "$archive" "$workdir/chart.tar.gz"
tar -tzf "$workdir/chart.tar.gz" > /dev/null

# Use a trusted config and ignore file from the private working directory.
printf '[extend]\nuseDefault = true\n' > "$workdir/gitleaks.toml"
gitleaks dir --config "$workdir/gitleaks.toml" --gitleaks-ignore-path "$workdir" \
    --ignore-gitleaks-allow --max-archive-depth 2 --redact=100 "$workdir/chart.tar.gz"
