#!/usr/bin/env bash
# Compile and test the committed engine/storage sources independently of the GUI.
set -euo pipefail
repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
blood="${BLOOD_BIN:-blood}"
blood="$(command -v "$blood")"
test "$("$blood" --version | grep -c 'blood 0\.0\.30')" -eq 1
export BLOOD_JOBS="${BLOOD_JOBS:-2}"
work="$(mktemp -d)"
trap 'rm -rf -- "$work"' EXIT
mkdir "$work/core" "$work/storage"
cp "$repo/tests/core/package.blood" "$repo/tests/core/package.lock" "$work/core/"
cp "$repo/native/src/lib.blood" "$repo/native/src/tools.blood" "$repo/native/src/reference_tests.blood" "$work/core/"
cp -R "$repo/native/src/exact" "$work/core/"
cp "$repo/tests/storage/package.blood" "$repo/native/src/storage.blood" "$work/storage/"
(
    cd "$work/core"
    sha256sum package.lock > package-lock.sha256
    "$blood" pkg fetch
    sha256sum -c package-lock.sha256
    "$blood" --frozen check --all-errors
    "$blood" --frozen test --engine native
    "$blood" --frozen test --engine vm
)
(
    cd "$work/storage"
    "$blood" check --all-errors
    "$blood" test --engine native
)
