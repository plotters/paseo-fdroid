#!/usr/bin/env bash
# Print the one-tap add-repo URL (repo URL + repo signing-cert fingerprint).
set -euo pipefail
cd "$(cd "$(dirname "$0")/.." && pwd)"
if [ -f .keystore-password ]; then PW="$(cat .keystore-password)"; else PW="$FDROID_KEYSTORE_PASS"; fi
FP="$(keytool -list -v -keystore keystore.p12 -storepass "$PW" 2>/dev/null \
  | grep -i 'SHA256:' | head -1 | sed 's/.*SHA256: *//' | tr -d ' :' | tr 'a-f' 'A-F')"
REPO_URL="$(grep '^repo_url:' config.yml | head -1 | sed 's/^repo_url: *"\?//; s/"$//')"
echo "fingerprint: $FP"
echo "add-repo URL: ${REPO_URL}?fingerprint=${FP}"
