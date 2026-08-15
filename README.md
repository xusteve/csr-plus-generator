# CSR Generator API — Generate a Certificate Signing Request with one curl command

[![API Status](https://img.shields.io/badge/API-Online-brightgreen)](https://csr.plus/docs/api)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![ko-fi](https://img.shields.io/badge/Buy%20me%20a%20coffee-ko--fi-ff5e5b)](https://ko-fi.com/csrplus)

**Languages:** [English](README.md) · [中文](README.zh-CN.md) · [日本語](README.ja.md) · [Deutsch](README.de.md) · [Français](README.fr.md) · [Español](README.es.md)

---

A free CSR generation API for developers. Generate a certificate signing request (CSR) and a matching private key with a single `curl` command — **no signup, no API key, no account**. Stop pasting OpenSSL flags from memory; get a standards-compliant CSR for any certificate authority (Let's Encrypt, DigiCert, Sectigo, GlobalSign, or your internal CA) in seconds.

- **Free & unlimited basics** — no registration, no API key, no credit card
- **Privacy-first** — private keys are generated in memory and destroyed immediately, never stored, never logged
- **RSA & ECDSA** — 2048/3072/4096-bit RSA or P-256/P-384 ECDSA
- **Passphrase support** — optionally encrypt the private key (PKCS#8) before it leaves the server

> ⚠️ **For development and testing.** Like every online CSR service, the API generates keys on a server. For production certificates, generate the key offline and keep it on your own hardware. The private key you generate here is not stored anywhere — but production keys belong on your machine.

---

## Quick Start

```bash
curl -X POST https://csr.plus/api/generate \
  -H "Content-Type: application/json" \
  -d '{"common_name": "example.com"}'
```

That's it. You get a CSR and a private key back as JSON, ready to paste into your CA's enrollment form.

```json
{
  "csr": "-----BEGIN CERTIFICATE REQUEST-----\nMIIB...",
  "private_key": "-----BEGIN PRIVATE KEY-----\nMIIE...",
  "algorithm": "RSA-2048",
  "created_at": "2026-08-15T10:00:00Z"
}
```

## Examples

Ready-to-run scripts live in [`examples/`](examples/):

| Script | Language | What it does |
|---|---|---|
| [`curl.sh`](examples/curl.sh) | Shell | Minimal one-liner example |
| [`generate_csr.sh`](examples/generate_csr.sh) | Shell (curl + jq) | Generates and saves `.csr` + `.key` files |
| [`generate_csr.py`](examples/generate_csr.py) | Python | Full CLI with all parameters |
| [`generate_csr.js`](examples/generate_csr.js) | Node.js (18+) | Full CLI with all parameters |
| [`verify_csr.sh`](examples/verify_csr.sh) | Shell | Verifies the result with OpenSSL |

### Shell (curl + jq)

```bash
# Generate and save to files
curl -s -X POST https://csr.plus/api/generate \
  -H "Content-Type: application/json" \
  -d '{"common_name": "example.com", "sans": ["www.example.com"]}' \
  | jq -r .csr > example.com.csr

curl -s -X POST https://csr.plus/api/generate \
  -H "Content-Type: application/json" \
  -d '{"common_name": "example.com", "sans": ["www.example.com"]}' \
  | jq -r .private_key > example.com.key
```

### Python

```python
import requests

resp = requests.post(
    "https://csr.plus/api/generate",
    json={
        "common_name": "example.com",
        "sans": ["www.example.com", "api.example.com"],
        "key_type": "ecdsa",
        "key_size": "P-256",
    },
)
resp.raise_for_status()
data = resp.json()

open("example.com.csr", "w").write(data["csr"])
open("example.com.key", "w").write(data["private_key"])
```

### Node.js

```js
const res = await fetch("https://csr.plus/api/generate", {
  method: "POST",
  headers: { "Content-Type": "application/json" },
  body: JSON.stringify({
    common_name: "example.com",
    organization: "ACME Inc",
    country: "US",
  }),
});
const { csr, private_key } = await res.json();
```

### Verify the CSR (OpenSSL)

```bash
openssl req -noout -text -verify -in example.com.csr
```

You should see `verify OK` and the subject fields you submitted.

---

## API Reference

### `POST /api/generate`

Generates a certificate signing request and matching private key. Request and response are JSON; everything happens over HTTPS with `Cache-Control: no-store`.

### Request body

| Field | Type | Required | Description |
|---|---|---|---|
| `common_name` | string | ✅ | The primary domain or identity, e.g. `example.com` or `*.example.com` |
| `sans` | array of string | ❌ | Subject Alternative Names, e.g. `["www.example.com", "api.example.com"]` |
| `organization` | string | ❌ | Organization (O). Needed for OV/EV certificates |
| `org_unit` | string | ❌ | Organizational unit (OU) |
| `country` | string | ❌ | Two-letter country code (ISO 3166-1), e.g. `US` |
| `state` | string | ❌ | State or province |
| `locality` | string | ❌ | City or locality |
| `email` | string | ❌ | Contact email |
| `key_type` | string | ❌ | `rsa` (default) or `ecdsa` |
| `key_size` | string | ❌ | RSA: `2048` (default) / `3072` / `4096`; ECDSA: `P-256` (default) / `P-384` |
| `passphrase` | string | ❌ | If set, the private key is returned encrypted (PKCS#8) |

### Response 200

| Field | Description |
|---|---|
| `csr` | PEM-encoded certificate signing request |
| `private_key` | PEM-encoded private key (encrypted if `passphrase` was provided) |
| `algorithm` | e.g. `RSA-2048`, `ECDSA-P-256` |
| `created_at` | ISO 8601 timestamp |

### Error codes

| Status | Scenario |
|---|---|
| `400` | Missing/invalid parameters (e.g. no `common_name`, unsupported `key_size`) |
| `405` | Method not allowed (only `POST`) |
| `413` | Request too large (e.g. `sans` array over the limit) |
| `429` | Rate limited (10 requests/minute/IP). Retry after the `Retry-After` header |
| `500` | Server error — the response body includes an error ID for support |

---

## Privacy & Security

- **No storage** — key pairs are generated in server memory and destroyed immediately after the response is sent
- **No logging** — generation never writes logs; nothing to leak
- **HTTPS only** — with `Cache-Control: no-store` and `X-Content-Type-Options: nosniff`
- **Rate limited** — 10 requests/minute per IP to keep the service free and abuse-resistant
- **Passphrase option** — encrypt the private key (PKCS#8) for defense in depth

For production use, keep your private key offline and generate it on your own machine — this API is designed for development, testing, and automation workflows.

---

## FAQ

**Is the private key stored?**
No. The key pair is created in server memory and destroyed immediately after your response is returned. Nothing is written to disk, database, or logs.

**Is this really free?**
Yes — no signup, no API key, no credit card. A generous rate limit keeps it that way.

**Is this safe for production certificates?**
This API is intended for development and testing. For production, generate the key on your own hardware and keep it there.

**Why would I use this instead of OpenSSL?**
Convenience and automation: one curl call in a CI/CD pipeline, a script, or an internal tool — no OpenSSL config files, no interactive prompts, no flag memorization.

**Which certificate authorities accept these CSRs?**
Any CA that accepts standard PKCS#10 requests: Let's Encrypt, DigiCert, Sectigo, GlobalSign, ZeroSSL, and private/internal CAs.

---

## License & Support

[MIT](LICENSE) © csr.plus

This project is free and open source. If it saves you time, [buy us a coffee](https://ko-fi.com/csrplus) — it keeps the API running.

- Website: [csr.plus](https://csr.plus)
- API docs: [csr.plus/docs/api](https://csr.plus/docs/api)

---

## All SSL Tools by csr.plus

A complete suite of free, privacy-first SSL/TLS tools — no signup required, available in 13 languages:

| Tool | Description | Link |
|---|---|---|
| **CSR Generator** | Generate a Certificate Signing Request and private key in your browser — RSA or ECDSA, SAN support | [csr.plus](https://csr.plus) |
| **SSL Certificate Checker** | Check any domain's SSL/TLS certificate: issuer, expiry countdown, chain, SANs | [csr.plus/check](https://csr.plus/check) |
| **CSR & Certificate Decoder** | Decode and inspect any CSR or certificate: subject, key info, extensions | [csr.plus/decoder](https://csr.plus/decoder) |
| **SSL Expiry Monitor** | 24/7 certificate expiry monitoring with email alerts — never miss a renewal | [csr.plus/monitor](https://csr.plus/monitor) |
| **CSR Generator API** | Generate CSRs programmatically with one curl call — no signup, no API key | [csr.plus/docs/api](https://csr.plus/docs/api) |

All tools are **free forever**, run **privacy-first** (keys never stored), and are available in **English, 中文, 日本語, Deutsch, Français, Español** and more.