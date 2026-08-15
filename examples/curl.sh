#!/usr/bin/env bash
set -euo pipefail

# One-line CSR generation example using curl.
# Usage: ./curl.sh [common_name] [sans...]
# Example: ./curl.sh example.com www.example.com api.example.com

COMMON_NAME="${1:-example.com}"
shift || true
SANS=("$@")

if [ ${#SANS[@]} -eq 0 ]; then
  curl -s -X POST https://csr.plus/api/generate \
    -H "Content-Type: application/json" \
    -d "{\"common_name\": \"${COMMON_NAME}\"}"
else
  SAN_JSON=$(printf '%s' "${SANS[@]}" | jq -R . | jq -s .)
  curl -s -X POST https://csr.plus/api/generate \
    -H "Content-Type: application/json" \
    -d "{\"common_name\": \"${COMMON_NAME}\", \"sans\": ${SAN_JSON}}"
fi