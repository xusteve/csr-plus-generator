# CSR Generator API — Genere una solicitud de firma de certificado (CSR) con un solo comando curl

[![Estado de API](https://img.shields.io/badge/API-Online-brightgreen)](https://csr.plus/docs/api)
[![Licencia: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![ko-fi](https://img.shields.io/badge/Buy%20me%20a%20coffee-ko--fi-ff5e5b)](https://ko-fi.com/csrplus)

**Idiomas:** [English](README.md) · [中文](README.zh-CN.md) · [日本語](README.ja.md) · [Deutsch](README.de.md) · [Français](README.fr.md) · [Español](README.es.md)

---

Una API gratuita de generación de CSR para desarrolladores. Genere una solicitud de firma de certificado (CSR) y la clave privada correspondiente con un solo comando `curl` — **sin registro, sin clave API, sin cuenta**. Olvídese de memorizar las opciones de OpenSSL; obtenga una CSR conforme a los estándares para cualquier autoridad de certificación (Let's Encrypt, DigiCert, Sectigo, GlobalSign o su AC interna) en segundos.

- **Gratis y funciones básicas ilimitadas** — sin registro, sin clave API, sin tarjeta de crédito
- **Privacidad primero** — las claves privadas se generan en memoria y se destruyen inmediatamente, nunca se almacenan, nunca se registran
- **RSA y ECDSA** — RSA de 2048/3072/4096 bits o ECDSA P-256/P-384
- **Soporte de frase de contraseña** — cifre opcionalmente la clave privada (PKCS#8) antes de que salga del servidor

> ⚠️ **Para desarrollo y pruebas.** Como cualquier servicio de CSR en línea, la API genera las claves en un servidor. Para certificados de producción, genere la clave fuera de línea y consérvela en su propio hardware. La clave privada que genere aquí no se almacena en ningún lugar — pero las claves de producción deben estar en su máquina.

---

## Inicio rápido

```bash
curl -X POST https://csr.plus/api/generate \
  -H "Content-Type: application/json" \
  -d '{"common_name": "example.com"}'
```

Eso es todo. Recibe una CSR y una clave privada en formato JSON, listas para pegar en el formulario de solicitud de su AC.

```json
{
  "csr": "-----BEGIN CERTIFICATE REQUEST-----\nMIIB...",
  "private_key": "-----BEGIN PRIVATE KEY-----\nMIIE...",
  "algorithm": "RSA-2048",
  "created_at": "2026-08-15T10:00:00Z"
}
```

## Ejemplos

### Shell (curl + jq)

```bash
# Generar y guardar en archivos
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

### Verificar la CSR (OpenSSL)

```bash
openssl req -noout -text -verify -in example.com.csr
```

Debería ver `verify OK` y los campos de sujeto que envió.

---

## Referencia de la API

### `POST /api/generate`

Genera una solicitud de firma de certificado y la clave privada correspondiente. La solicitud y la respuesta son JSON; todo se realiza a través de HTTPS con `Cache-Control: no-store`.

### Cuerpo de la solicitud

| Campo | Tipo | Requerido | Descripción |
|---|---|---|---|
| `common_name` | string | ✅ | El dominio o identidad principal, p. ej. `example.com` o `*.example.com` |
| `sans` | array de string | ❌ | Nombres alternativos del sujeto (SAN), p. ej. `["www.example.com", "api.example.com"]` |
| `organization` | string | ❌ | Organización (O). Necesario para certificados OV/EV |
| `org_unit` | string | ❌ | Unidad organizativa (OU) |
| `country` | string | ❌ | Código de país de dos letras (ISO 3166-1), p. ej. `US` |
| `state` | string | ❌ | Estado o provincia |
| `locality` | string | ❌ | Ciudad o localidad |
| `email` | string | ❌ | Correo electrónico de contacto |
| `key_type` | string | ❌ | `rsa` (predeterminado) o `ecdsa` |
| `key_size` | string | ❌ | RSA: `2048` (predeterminado) / `3072` / `4096`;ECDSA: `P-256` (predeterminado) / `P-384` |
| `passphrase` | string | ❌ | Si se define, la clave privada se devuelve cifrada (PKCS#8) |

### Respuesta 200

| Campo | Descripción |
|---|---|
| `csr` | Solicitud de firma de certificado codificada en PEM |
| `private_key` | Clave privada codificada en PEM (cifrada si se definió `passphrase`) |
| `algorithm` | p. ej. `RSA-2048`, `ECDSA-P-256` |
| `created_at` | Marca de tiempo ISO 8601 |

### Códigos de error

| Estado | Escenario |
|---|---|
| `400` | Parámetros faltantes/no válidos (p. ej. sin `common_name`, `key_size` no compatible) |
| `405` | Método no permitido (solo `POST`) |
| `413` | Solicitud demasiado grande (p. ej. array `sans` sobre el límite) |
| `429` | Límite de tasa alcanzado (10 solicitudes/minuto/IP). Reintente después del encabezado `Retry-After` |
| `500` | Error del servidor — el cuerpo de la respuesta incluye un ID de error para soporte |

---

## Privacidad y seguridad

- **Sin almacenamiento** — los pares de claves se generan en la memoria del servidor y se destruyen inmediatamente después de enviar la respuesta
- **Sin registros** — la generación nunca escribe registros; nada que filtrar
- **Solo HTTPS** — con `Cache-Control: no-store` y `X-Content-Type-Options: nosniff`
- **Límite de tasa** — 10 solicitudes/minuto por IP para mantener el servicio gratuito y resistente al abuso
- **Opción de frase de contraseña** — cifre la clave privada (PKCS#8) para defensa en profundidad

Para producción, conserve su clave privada fuera de línea y genérela en su propia máquina — esta API está diseñada para flujos de desarrollo, pruebas y automatización.

---

## Preguntas frecuentes

**¿Se almacena la clave privada?**
No. El par de claves se crea en la memoria del servidor y se destruye inmediatamente después de devolver su respuesta. No se escribe nada en disco, base de datos ni registros.

**¿Es realmente gratis?**
Sí — sin registro, sin clave API, sin tarjeta de crédito. Un límite de tasa generoso lo mantiene así.

**¿Es seguro para certificados de producción?**
Esta API está pensada para desarrollo y pruebas. Para producción, genere la clave en su propio hardware y consérvela allí.

**¿Por qué usar esto en lugar de OpenSSL?**
Conveniencia y automatización: una llamada curl en un pipeline de CI/CD, un script o una herramienta interna — sin archivos de configuración de OpenSSL, sin avisos interactivos, sin memorizar opciones.

**¿Qué autoridades de certificación aceptan estas CSR?**
Cualquier AC que acepte solicitudes PKCS#10 estándar: Let's Encrypt, DigiCert, Sectigo, GlobalSign, ZeroSSL y AC privadas/internas.

---

## Licencia y soporte

[MIT](LICENSE) © csr.plus

Este proyecto es gratuito y de código abierto. Si le ahorra tiempo, [invítenos un café](https://ko-fi.com/csrplus) — mantiene la API en funcionamiento.

- Sitio web: [csr.plus](https://csr.plus)
- Documentación de la API: [csr.plus/docs/api](https://csr.plus/docs/api)

---

## Todas las herramientas SSL de csr.plus

Una suite completa de herramientas SSL/TLS gratuitas y respetuosas con la privacidad — sin registro, disponibles en 13 idiomas:

| Herramienta | Descripción | Enlace |
|---|---|---|
| **Generador de CSR** | Genere una CSR y una clave privada en su navegador — RSA o ECDSA, soporte SAN | [csr.plus](https://csr.plus) |
| **Comprobador de certificados SSL** | Compruebe el certificado SSL/TLS de cualquier dominio: emisor, cuenta atrás de expiración, cadena, SAN | [csr.plus/check](https://csr.plus/check) |
| **Decodificador de CSR y certificados** | Decodifique e inspeccione cualquier CSR o certificado: sujeto, información de clave, extensiones | [csr.plus/decoder](https://csr.plus/decoder) |
| **Monitor de expiración SSL** | Vigilancia 24/7 de la expiración de certificados con alertas por correo — nunca pierda una renovación | [csr.plus/monitor](https://csr.plus/monitor) |
| **API de generación de CSR** | Genere CSR mediante programación con una llamada curl — sin registro, sin clave API | [csr.plus/docs/api](https://csr.plus/docs/api) |

Todas las herramientas son **gratis para siempre**, respetan la **privacidad** (las claves nunca se almacenan) y están disponibles en **English, 中文, 日本語, Deutsch, Français, Español** y más idiomas.