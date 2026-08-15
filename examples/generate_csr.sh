#!/usr/bin/env bash
set -euo pipefail

# Generate a CSR and private key with curl + jq, saving both to files.
# Usage: ./generate_csr.sh example.com [sans...]
# Example: ./generate_csr.sh example.com www.example.com api.example.com

API_URL="https://csr.plus/api/generate"
COMMON_NAME="${1:-example.com}"
shift || true

build_json() {
  local cn="$1"; shift
  local sans=("$@")
  if [ ${#sans[@]} -eq 0 ]; then
    jq -n --arg cn "$cn" '{common_name: $cn}'
  else
    jq -n --arg cn "$cn" '{common_name: $cn, sans: $ARGS.positional}' --args "${sans[@]}"
  fi
}

REQ_JSON=$(build_json "$COMMON_NAME" "$@")
RESP=$(curl -s -X POST "$API_URL" -H "Content-Type: application/json" -d "$REQ_JSON")

echo "$RESP" | jq -r .csr > "${COMMON_NAME}.csr"
echo "$RESP" | jq -r .private_key > "${COMMON_NAME}.key"
chmod 600 "${COMMON_NAME}.key"

echo "Saved ${COMMON_NAME}.csr and ${COMMON_NAME}.key"