#!/usr/bin/env bash
# Decrypt a report's output.log. Usage: bash open.sh <slug> [report-dir]
set -euo pipefail
SLUG="${1:?usage: open.sh <slug> [report-dir]}"
D="/tmp/$SLUG"
gpg --batch -q --pinentry-mode loopback --passphrase-file "$D/key" -d "${2:-$D/remote/reports/latest}/output.log"
