#!/usr/bin/env bash
# Index the APKs in fdroid/repo and (re)sign the repo index with keystore.p12.
# Requires fdroidserver: pip install fdroidserver
set -euo pipefail
cd "$(cd "$(dirname "$0")/.." && pwd)"
fdroid update
./scripts/print-url.sh
