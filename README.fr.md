# CSR Generator API — Générez une demande de signature de certificat (CSR) avec une seule commande curl

[![Statut API](https://img.shields.io/badge/API-Online-brightgreen)](https://csr.plus/docs/api)
[![Licence: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![ko-fi](https://img.shields.io/badge/Buy%20me%20a%20coffee-ko--fi-ff5e5b)](https://ko-fi.com/csrplus)

**Langues :** [English](README.md) · [中文](README.zh-CN.md) · [日本語](README.ja.md) · [Deutsch](README.de.md) · [Français](README.fr.md) · [Español](README.es.md)

---

Une API gratuite de génération de CSR pour les développeurs. Générez une demande de signature de certificat (CSR) et la clé privée correspondante avec une seule commande `curl` — **sans inscription, sans clé API, sans compte**. Fini de mémoriser les options d'OpenSSL : obtenez une CSR conforme aux normes pour n'importe quelle autorité de certification (Let's Encrypt, DigiCert, Sectigo, GlobalSign ou votre AC interne) en quelques secondes.

- **Gratuit et fonctions de base illimitées** — sans inscription, sans clé API, sans carte bancaire
- **Confidentialité d'abord** — les clés privées sont générées en mémoire et détruites immédiatement, jamais stockées, jamais journalisées
- **RSA & ECDSA** — RSA 2048/3072/4096 bits ou ECDSA P-256/P-384
- **Support de phrase secrète** — chiffrement optionnel de la clé privée (PKCS#8) avant qu'elle ne quitte le serveur

> ⚠️ **Pour le développement et les tests.** Comme tout service de CSR en ligne, l'API génère les clés sur un serveur. Pour les certificats de production, générez la clé hors ligne et conservez-la sur votre propre matériel. La clé privée générée ici n'est stockée nulle part — mais les clés de production doivent rester sur votre machine.

---

## Démarrage rapide

```bash
curl -X POST https://csr.plus/api/generate \
  -H "Content-Type: application/json" \
  -d '{"common_name": "example.com"}'
```

C'est tout. Vous recevez une CSR et une clé privée au format JSON, prêtes à coller dans le formulaire de commande de votre AC.

```json
{
  "csr": "-----BEGIN CERTIFICATE REQUEST-----\nMIIB...",
  "private_key": "-----BEGIN PRIVATE KEY-----\nMIIE...",
  "algorithm": "RSA-2048",
  "created_at": "2026-08-15T10:00:00Z"
}
```

## Exemples

### Shell (curl + jq)

```bash
# Générer et enregistrer dans des fichiers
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

### Vérifier la CSR (OpenSSL)

```bash
openssl req -noout -text -verify -in example.com.csr
```

Vous devriez voir `verify OK` et les champs de sujet que vous avez soumis.

---

## Référence de l'API

### `POST /api/generate`

Génère une demande de signature de certificat et la clé privée correspondante. La requête et la réponse sont en JSON ; tout se fait en HTTPS avec `Cache-Control: no-store`.

### Corps de la requête

| Champ | Type | Requis | Description |
|---|---|---|---|
| `common_name` | string | ✅ | Le domaine ou l'identité principal, ex. `example.com` ou `*.example.com` |
| `sans` | tableau de string | ❌ | Noms alternatifs du sujet (SAN), ex. `["www.example.com", "api.example.com"]` |
| `organization` | string | ❌ | Organisation (O). Nécessaire pour les certificats OV/EV |
| `org_unit` | string | ❌ | Unité organisationnelle (OU) |
| `country` | string | ❌ | Code pays à deux lettres (ISO 3166-1), ex. `US` |
| `state` | string | ❌ | État ou province |
| `locality` | string | ❌ | Ville ou localité |
| `email` | string | ❌ | E-mail de contact |
| `key_type` | string | ❌ | `rsa` (défaut) ou `ecdsa` |
| `key_size` | string | ❌ | RSA : `2048` (défaut) / `3072` / `4096` ;ECDSA : `P-256` (défaut) / `P-384` |
| `passphrase` | string | ❌ | Si défini, la clé privée est renvoyée chiffrée (PKCS#8) |

### Réponse 200

| Champ | Description |
|---|---|
| `csr` | Demande de signature de certificat encodée PEM |
| `private_key` | Clé privée encodée PEM (chiffrée si `passphrase` est défini) |
| `algorithm` | ex. `RSA-2048`, `ECDSA-P-256` |
| `created_at` | Horodatage ISO 8601 |

### Codes d'erreur

| Statut | Scénario |
|---|---|
| `400` | Paramètres manquants/invalides (ex. pas de `common_name`, `key_size` non pris en charge) |
| `405` | Méthode non autorisée (uniquement `POST`) |
| `413` | Requête trop volumineuse (ex. tableau `sans` au-dessus de la limite) |
| `429` | Limite de débit atteinte (10 requêtes/minute/IP). Réessayez après l'en-tête `Retry-After` |
| `500` | Erreur serveur — la réponse contient un ID d'erreur pour le support |

---

## Confidentialité & Sécurité

- **Aucun stockage** — les paires de clés sont générées dans la mémoire du serveur et détruites immédiatement après l'envoi de la réponse
- **Aucune journalisation** — la génération n'écrit jamais de journaux ; rien à fuiter
- **HTTPS uniquement** — avec `Cache-Control: no-store` et `X-Content-Type-Options: nosniff`
- **Limite de débit** — 10 requêtes/minute par IP pour garder le service gratuit et résistant aux abus
- **Option de phrase secrète** — chiffrer la clé privée (PKCS#8) pour une défense en profondeur

Pour la production, conservez votre clé privée hors ligne et générez-la sur votre propre machine — cette API est conçue pour les flux de développement, de test et d'automatisation.

---

## FAQ

**La clé privée est-elle stockée ?**
Non. La paire de clés est créée dans la mémoire du serveur et détruite immédiatement après l'envoi de votre réponse. Rien n'est écrit sur disque, en base de données ou dans des journaux.

**C'est vraiment gratuit ?**
Oui — sans inscription, sans clé API, sans carte bancaire. Une limite de débit généreuse le garantit.

**Est-ce sûr pour les certificats de production ?**
Cette API est destinée au développement et aux tests. Pour la production, générez la clé sur votre propre matériel et conservez-la là-bas.

**Pourquoi utiliser ceci plutôt qu'OpenSSL ?**
Praticité et automatisation : un appel curl dans un pipeline CI/CD, un script ou un outil interne — pas de fichiers de configuration OpenSSL, pas de invites interactives, pas d'options à mémoriser.

**Quelles autorités de certification acceptent ces CSR ?**
Toute AC acceptant les demandes PKCS#10 standard : Let's Encrypt, DigiCert, Sectigo, GlobalSign, ZeroSSL et les AC privées/internes.

---

## Licence & Support

[MIT](LICENSE) © csr.plus

Ce projet est gratuit et open source. S'il vous fait gagner du temps, [offrez-nous un café](https://ko-fi.com/csrplus) — cela maintient l'API en fonctionnement.

- Site web : [csr.plus](https://csr.plus)
- Documentation API : [csr.plus/docs/api](https://csr.plus/docs/api)

---

## Tous les outils SSL de csr.plus

Une suite complète d'outils SSL/TLS gratuits et respectueux de la vie privée — sans inscription, disponibles en 13 langues :

| Outil | Description | Lien |
|---|---|---|
| **Générateur de CSR** | Générez une CSR et une clé privée dans votre navigateur — RSA ou ECDSA, support SAN | [csr.plus](https://csr.plus) |
| **Vérificateur de certificat SSL** | Vérifiez le certificat SSL/TLS de n'importe quel domaine : émetteur, compte à rebours d'expiration, chaîne, SAN | [csr.plus/check](https://csr.plus/check) |
| **Décodeur CSR & certificat** | Décodez et inspectez toute CSR ou certificat : sujet, informations de clé, extensions | [csr.plus/decoder](https://csr.plus/decoder) |
| **Surveillance d'expiration SSL** | Surveillance 24h/24 de l'expiration des certificats avec alertes e-mail — ne manquez plus jamais un renouvellement | [csr.plus/monitor](https://csr.plus/monitor) |
| **API de génération de CSR** | Générez des CSR par programmation avec un appel curl — sans inscription, sans clé API | [csr.plus/docs/api](https://csr.plus/docs/api) |

Tous les outils sont **gratuits pour toujours**, **respectueux de la vie privée** (les clés ne sont jamais stockées) et disponibles en **English, 中文, 日本語, Deutsch, Français, Español** et plus encore.