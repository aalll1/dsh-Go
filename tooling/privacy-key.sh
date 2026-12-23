#!/usr/bin/env bash
# Generate once on a trusted machine. Keep the entire directory private.
set -euo pipefail
umask 077
dir="${DSH_PRIVACY_KEY_DIR:-$HOME/.local/share/dsh-go-privacy}"
mkdir -p "$(dirname "$dir")"
mkdir -m 700 "$dir" || { echo "Refusing to overwrite a signing directory" >&2; exit 1; }
cd "$dir"
export DSH_KEY_PASSWORD="$(openssl rand -hex 32)"
test "${#DSH_KEY_PASSWORD}" -eq 64
keytool -genkeypair -storetype PKCS12 -keystore release.p12 -alias privacy \
  -keyalg RSA -keysize 3072 -validity 10950 -dname "CN=DSH Go Privacy" \
  -storepass:env DSH_KEY_PASSWORD -keypass:env DSH_KEY_PASSWORD
printf 'storeFile=%s/release.p12\nkeyAlias=privacy\nstorePassword=%s\nkeyPassword=%s\n' \
  "$PWD" "$DSH_KEY_PASSWORD" "$DSH_KEY_PASSWORD" >signing.properties
keytool -exportcert -alias privacy -keystore release.p12 -storepass:env DSH_KEY_PASSWORD \
  | sha256sum | cut -d' ' -f1 >certificate.sha256
unset DSH_KEY_PASSWORD
echo "Keep this directory private. Set DSH_PRIVACY_SIGNING=$PWD/signing.properties"
