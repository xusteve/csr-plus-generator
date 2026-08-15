#!/usr/bin/env bash
set -euo pipefail

# Verify a generated CSR with OpenSSL.
# Usage: ./verify_csr.sh example.com.csr

CSR_FILE="${1:-example.com.csr}"

if [ ! -f "$CSR_FILE" ]; then
  echo "Error: $CSR_FILE not found. Generate it first with generate_csr.sh" >&2
  exit 1
fi

openssl req -noout -text -verify -in "$CSR_FILE"