#!/usr/bin/env python3
"""Generate a CSR and private key via the csr.plus API.

Usage:
    python3 generate_csr.py example.com --sans www.example.com api.example.com --key-type ecdsa --key-size P-256

Dependencies:
    pip install requests
"""
import argparse
import sys

import requests


def main() -> int:
    parser = argparse.ArgumentParser(description="Generate a CSR with csr.plus API")
    parser.add_argument("common_name", help="Primary domain, e.g. example.com")
    parser.add_argument("--sans", nargs="*", default=None, help="Subject Alternative Names")
    parser.add_argument("--organization", default=None)
    parser.add_argument("--org-unit", default=None)
    parser.add_argument("--country", default=None)
    parser.add_argument("--state", default=None)
    parser.add_argument("--locality", default=None)
    parser.add_argument("--email", default=None)
    parser.add_argument("--key-type", choices=["rsa", "ecdsa"], default="rsa")
    parser.add_argument("--key-size", default=None, help="RSA: 2048/3072/4096; ECDSA: P-256/P-384")
    parser.add_argument("--passphrase", default=None)
    parser.add_argument("--out-dir", default=".", help="Directory to write output files")
    args = parser.parse_args()

    payload = {
        "common_name": args.common_name,
        "sans": args.sans,
        "organization": args.organization,
        "org_unit": args.org_unit,
        "country": args.country,
        "state": args.state,
        "locality": args.locality,
        "email": args.email,
        "key_type": args.key_type,
        "key_size": args.key_size,
        "passphrase": args.passphrase,
    }
    payload = {k: v for k, v in payload.items() if v is not None}

    resp = requests.post("https://csr.plus/api/generate", json=payload, timeout=30)
    resp.raise_for_status()
    data = resp.json()

    csr_path = f"{args.out_dir.rstrip('/')}/{args.common_name}.csr"
    key_path = f"{args.out_dir.rstrip('/')}/{args.common_name}.key"
    with open(csr_path, "w") as f:
        f.write(data["csr"])
    with open(key_path, "w") as f:
        f.write(data["private_key"])
    print(f"Wrote {csr_path} and {key_path}")
    return 0


if __name__ == "__main__":
    sys.exit(main())