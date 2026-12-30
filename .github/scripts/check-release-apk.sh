#!/usr/bin/env bash
# 새 APK가 이전 릴리스 위에 덮어 설치될 수 있는지 확인한다 (ADR-005).
# 사용법: check-release-apk.sh <새 APK> <이전 릴리스 APK>
set -euo pipefail

tools="$ANDROID_HOME/build-tools/$(ls "$ANDROID_HOME/build-tools" | sort -V | tail -1)"

version_code() {
  "$tools/aapt2" dump badging "$1" | sed -n "s/^package:.* versionCode='\([0-9]*\)'.*/\1/p"
}

cert_sha256() {
  "$tools/apksigner" verify --print-certs "$1" | sed -n 's/.*certificate SHA-256 digest: //p' | sort -u
}

new_code=$(version_code "$1")
old_code=$(version_code "$2")
new_cert=$(cert_sha256 "$1")
old_cert=$(cert_sha256 "$2")
echo "versionCode: 이전 $old_code, 새 버전 $new_code"
echo "인증서 SHA-256: 이전 $old_cert, 새 버전 $new_cert"

if ! [ "$new_code" -gt "$old_code" ]; then
  echo "::error::versionCode가 이전 릴리스보다 커야 한다. pubspec.yaml의 + 뒤 숫자를 올린다"
  exit 1
fi
if [ -z "$new_cert" ] || [ "$new_cert" != "$old_cert" ]; then
  echo "::error::서명 인증서가 이전 릴리스와 다르다. ANDROID_KEYSTORE_BASE64 secret을 확인한다"
  exit 1
fi
