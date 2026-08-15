# CSR Generator API — Erzeugen Sie eine Zertifikatsignieranfrage (CSR) mit einem einzigen curl-Befehl

[![API Status](https://img.shields.io/badge/API-Online-brightgreen)](https://csr.plus/docs/api)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![ko-fi](https://img.shields.io/badge/Buy%20me%20a%20coffee-ko--fi-ff5e5b)](https://ko-fi.com/csrplus)

**Sprachen:** [English](README.md) · [中文](README.zh-CN.md) · [日本語](README.ja.md) · [Deutsch](README.de.md) · [Français](README.fr.md) · [Español](README.es.md)

---

Eine kostenlose CSR-Generierungs-API für Entwickler. Erzeugen Sie eine Zertifikatsignieranfrage (CSR) und den passenden privaten Schlüssel mit einem einzigen `curl`-Befehl — **keine Anmeldung, kein API-Key, kein Konto**. Schluss mit dem Auswendiglernen von OpenSSL-Flags: Erhalten Sie in Sekunden eine standardkonforme CSR für jede Zertifizierungsstelle (Let's Encrypt, DigiCert, Sectigo, GlobalSign oder Ihre interne CA).

- **Kostenlos & Basisfunktionen unbegrenzt** — keine Registrierung, kein API-Key, keine Kreditkarte
- **Datenschutz zuerst** — Private Schlüssel werden im Speicher erzeugt und sofort vernichtet, niemals gespeichert, niemals protokolliert
- **RSA & ECDSA** — 2048/3072/4096-Bit-RSA oder P-256/P-384-ECDSA
- **Passphrase-Support** — Optionalen PKCS#8-verschlüsselten privaten Schlüssel, bevor er den Server verlässt

> ⚠️ **Für Entwicklung und Tests.** Wie bei jedem Online-CSR-Dienst werden die Schlüssel auf einem Server erzeugt. Für Produktionszertifikate erzeugen Sie den Schlüssel offline und bewahren Sie ihn auf Ihrer eigenen Hardware auf. Der hier erzeugte private Schlüssel wird nirgendwo gespeichert — aber Produktionsschlüssel gehören auf Ihre eigene Maschine.

---

## Schnellstart

```bash
curl -X POST https://csr.plus/api/generate \
  -H "Content-Type: application/json" \
  -d '{"common_name": "example.com"}'
```

Das war's. Sie erhalten eine CSR und einen privaten Schlüssel als JSON zurück, bereit zum Einfügen in das Antragsformular Ihrer CA.

```json
{
  "csr": "-----BEGIN CERTIFICATE REQUEST-----\nMIIB...",
  "private_key": "-----BEGIN PRIVATE KEY-----\nMIIE...",
  "algorithm": "RSA-2048",
  "created_at": "2026-08-15T10:00:00Z"
}
```

## Beispiele

### Shell (curl + jq)

```bash
# Erzeugen und in Dateien speichern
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

### CSR verifizieren (OpenSSL)

```bash
openssl req -noout -text -verify -in example.com.csr
```

Sie sollten `verify OK` und die von Ihnen übermittelten Subject-Felder sehen.

---

## API-Referenz

### `POST /api/generate`

Erzeugt eine Zertifikatsignieranfrage und den passenden privaten Schlüssel. Anfrage und Antwort sind JSON; alles läuft über HTTPS mit `Cache-Control: no-store`.

### Anfrage-Body

| Feld | Typ | Erforderlich | Beschreibung |
|---|---|---|---|
| `common_name` | string | ✅ | Die primäre Domäne oder Identität, z. B. `example.com` oder `*.example.com` |
| `sans` | Array von string | ❌ | Subject Alternative Names, z. B. `["www.example.com", "api.example.com"]` |
| `organization` | string | ❌ | Organisation (O). Für OV/EV-Zertifikate erforderlich |
| `org_unit` | string | ❌ | Organisationseinheit (OU) |
| `country` | string | ❌ | Zweistelliger Ländercode (ISO 3166-1), z. B. `US` |
| `state` | string | ❌ | Bundesland/Provinz |
| `locality` | string | ❌ | Stadt/Ort |
| `email` | string | ❌ | Kontakt-E-Mail |
| `key_type` | string | ❌ | `rsa` (Standard) oder `ecdsa` |
| `key_size` | string | ❌ | RSA: `2048` (Standard) / `3072` / `4096`;ECDSA: `P-256` (Standard) / `P-384` |
| `passphrase` | string | ❌ | Wenn gesetzt, wird der private Schlüssel verschlüsselt (PKCS#8) zurückgegeben |

### Antwort 200

| Feld | Beschreibung |
|---|---|
| `csr` | PEM-kodierte Zertifikatsignieranfrage |
| `private_key` | PEM-kodierter privater Schlüssel (verschlüsselt, wenn `passphrase` gesetzt) |
| `algorithm` | z. B. `RSA-2048`, `ECDSA-P-256` |
| `created_at` | ISO-8601-Zeitstempel |

### Fehlercodes

| Status | Szenario |
|---|---|
| `400` | Fehlende/ungültige Parameter (z. B. kein `common_name`, nicht unterstützte `key_size`) |
| `405` | Methode nicht erlaubt (nur `POST`) |
| `413` | Anfrage zu groß (z. B. `sans`-Array über dem Limit) |
| `429` | Rate-Limit erreicht (10 Anfragen/Minute/IP). Warten Sie auf den `Retry-After`-Header |
| `500` | Serverfehler — die Antwort enthält eine Fehler-ID für den Support |

---

## Datenschutz & Sicherheit

- **Keine Speicherung** — Schlüsselpaare werden im Serverspeicher erzeugt und unmittelbar nach dem Senden der Antwort vernichtet
- **Keine Protokollierung** — die Generierung schreibt niemals Logs; es gibt nichts, was auslaufen könnte
- **Nur HTTPS** — mit `Cache-Control: no-store` und `X-Content-Type-Options: nosniff`
- **Rate-Limit** — 10 Anfragen/Minute pro IP, um den Dienst kostenlos und missbrauchssicher zu halten
- **Passphrase-Option** — privaten Schlüssel (PKCS#8) für Defense-in-Depth verschlüsseln

Für den Produktionseinsatz erzeugen Sie Ihren privaten Schlüssel offline auf Ihrer eigenen Maschine — diese API ist für Entwicklungs-, Test- und Automatisierungsworkflows konzipiert.

---

## FAQ

**Wird der private Schlüssel gespeichert?**
Nein. Das Schlüsselpaar wird im Serverspeicher erzeugt und unmittelbar nach der Antwort vernichtet. Es wird nichts auf Festplatte, Datenbank oder in Logs geschrieben.

**Ist das wirklich kostenlos?**
Ja — keine Anmeldung, kein API-Key, keine Kreditkarte. Ein großzügiges Rate-Limit hält das aufrecht.

**Ist das sicher für Produktionszertifikate?**
Diese API ist für Entwicklung und Tests gedacht. Für die Produktion erzeugen Sie den Schlüssel auf Ihrer eigenen Hardware und bewahren Sie ihn dort auf.

**Warum sollte ich das statt OpenSSL verwenden?**
Bequemlichkeit und Automatisierung: ein curl-Aufruf in einer CI/CD-Pipeline, einem Skript oder einem internen Tool — keine OpenSSL-Konfigurationsdateien, keine interaktiven Eingabeaufforderungen, kein Auswendiglernen von Flags.

**Welche Zertifizierungsstellen akzeptieren diese CSRs?**
Jede CA, die Standard-PKCS#10-Anfragen akzeptiert: Let's Encrypt, DigiCert, Sectigo, GlobalSign, ZeroSSL sowie private/interne CAs.

---

## Lizenz & Support

[MIT](LICENSE) © csr.plus

Dieses Projekt ist kostenlos und Open Source. Wenn es Ihnen Zeit spart, [spendieren Sie uns einen Kaffee](https://ko-fi.com/csrplus) — das hält die API am Laufen.

- Website: [csr.plus](https://csr.plus)
- API-Dokumentation: [csr.plus/docs/api](https://csr.plus/docs/api)

---

## Alle SSL-Tools von csr.plus

Eine komplette Suite kostenloser, datenschutzfreundlicher SSL/TLS-Tools — keine Anmeldung erforderlich, verfügbar in 13 Sprachen:

| Tool | Beschreibung | Link |
|---|---|---|
| **CSR-Generator** | Erzeugen Sie CSR und privaten Schlüssel im Browser — RSA oder ECDSA, SAN-Unterstützung | [csr.plus](https://csr.plus) |
| **SSL-Zertifikatschecker** | Prüfen Sie das SSL/TLS-Zertifikat jeder Domäne: Aussteller, Ablauf-Countdown, Kette, SANs | [csr.plus/check](https://csr.plus/check) |
| **CSR- & Zertifikat-Decoder** | Dekodieren und prüfen Sie jede CSR oder jedes Zertifikat: Subject, Schlüsselinformationen, Erweiterungen | [csr.plus/decoder](https://csr.plus/decoder) |
| **SSL-Ablaufmonitor** | 24/7-Überwachung des Zertifikatsablaufs mit E-Mail-Benachrichtigungen — nie wieder eine Verlängerung verpassen | [csr.plus/monitor](https://csr.plus/monitor) |
| **CSR-Generierungs-API** | Generieren Sie CSRs programmatisch mit einem curl-Aufruf — keine Anmeldung, kein API-Key | [csr.plus/docs/api](https://csr.plus/docs/api) |

Alle Tools sind **für immer kostenlos**, laufen **datenschutzfreundlich** (Schlüssel werden nie gespeichert) und sind verfügbar in **English, 中文, 日本語, Deutsch, Français, Español** und weiteren Sprachen.