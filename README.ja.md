# CSR Generator API — 1 つの curl コマンドで CSR を生成

[![API Status](https://img.shields.io/badge/API-Online-brightgreen)](https://csr.plus/docs/api)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![ko-fi](https://img.shields.io/badge/Buy%20me%20a%20coffee-ko--fi-ff5e5b)](https://ko-fi.com/csrplus)

**言語:** [English](README.md) · [中文](README.zh-CN.md) · [日本語](README.ja.md) · [Deutsch](README.de.md) · [Français](README.fr.md) · [Español](README.es.md)

---

開発者向けの無料 CSR 生成 API。`curl` コマンド 1 つで証明書署名要求 (CSR) と対応する秘密鍵を生成できます — **登録不要、API キー不要、アカウント不要**。OpenSSL のフラグを覚える必要はもうありません。Let's Encrypt、DigiCert、Sectigo、GlobalSign、または社内 CA など、あらゆる証明書認証局 (CA) に提出できる標準準拠の CSR を数秒で作成できます。

- **無料 & 基本機能は無制限** — 登録不要、API キー不要、クレジットカード不要
- **プライバシー最優先** — 秘密鍵はメモリ上で生成され、即座に破棄。保存もログ記録も一切なし
- **RSA & ECDSA 対応** — 2048/3072/4096 ビット RSA または P-256/P-384 ECDSA
- **パスフレーズ対応** — 秘密鍵をサーバーから送信する前に PKCS#8 で暗号化可能

> ⚠️ **開発・テスト用です。** 他のオンライン CSR サービスと同様、この API はサーバー上で鍵を生成します。本番用証明書の鍵はオフラインで生成し、ご自身のハードウェアで管理してください。ここで生成した秘密鍵はどこにも保存されません — ただし本番用の鍵はご自身のマシンで管理するべきです。

---

## クイックスタート

```bash
curl -X POST https://csr.plus/api/generate \
  -H "Content-Type: application/json" \
  -d '{"common_name": "example.com"}'
```

これだけです。CSR と秘密鍵が JSON で返り、そのまま CA の申請フォームに貼り付けられます。

```json
{
  "csr": "-----BEGIN CERTIFICATE REQUEST-----\nMIIB...",
  "private_key": "-----BEGIN PRIVATE KEY-----\nMIIE...",
  "algorithm": "RSA-2048",
  "created_at": "2026-08-15T10:00:00Z"
}
```

## 使用例

### Shell (curl + jq)

```bash
# 生成してファイルに保存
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

### CSR の検証 (OpenSSL)

```bash
openssl req -noout -text -verify -in example.com.csr
```

`verify OK` と、送信したサブジェクト項目が表示されるはずです。

---

## API リファレンス

### `POST /api/generate`

証明書署名要求と対応する秘密鍵を生成します。リクエストとレスポンスは JSON です。すべて HTTPS 上で行われ、`Cache-Control: no-store` が付与されます。

### リクエストボディ

| フィールド | 型 | 必須 | 説明 |
|---|---|---|---|
| `common_name` | string | ✅ | プライマリドメインまたは識別子。例: `example.com` または `*.example.com` |
| `sans` | string の配列 | ❌ | サブジェクト代替名 (SAN)。例: `["www.example.com", "api.example.com"]` |
| `organization` | string | ❌ | 組織名 (O)。OV/EV 証明書に必要 |
| `org_unit` | string | ❌ | 組織単位 (OU) |
| `country` | string | ❌ | 2 文字の国コード (ISO 3166-1)。例: `US` |
| `state` | string | ❌ | 都道府県/州 |
| `locality` | string | ❌ | 市区町村 |
| `email` | string | ❌ | 連絡先メールアドレス |
| `key_type` | string | ❌ | `rsa`(デフォルト)または `ecdsa` |
| `key_size` | string | ❌ | RSA: `2048`(デフォルト)/ `3072` / `4096`;ECDSA: `P-256`(デフォルト)/ `P-384` |
| `passphrase` | string | ❌ | 設定すると、秘密鍵が PKCS#8 暗号化形式で返されます |

### レスポンス 200

| フィールド | 説明 |
|---|---|
| `csr` | PEM エンコードされた証明書署名要求 |
| `private_key` | PEM エンコードされた秘密鍵(`passphrase` 設定時は暗号化形式) |
| `algorithm` | 例: `RSA-2048`、`ECDSA-P-256` |
| `created_at` | ISO 8601 タイムスタンプ |

### エラーコード

| ステータス | シナリオ |
|---|---|
| `400` | パラメータの欠落/不正(`common_name` なし、`key_size` 未対応など) |
| `405` | 許可されていないメソッド(`POST` のみ) |
| `413` | リクエストが大きすぎる(`sans` 配列が上限超過など) |
| `429` | レート制限(1 IP あたり 10 回/分)。`Retry-After` ヘッダーに従い再試行 |
| `500` | サーバーエラー — レスポンスボディにエラー ID が含まれます |

---

## プライバシーとセキュリティ

- **保存なし** — 鍵ペアはサーバーメモリ上で生成され、レスポンス送信後すぐに破棄されます
- **ログなし** — 生成時にログは一切書き込まれません。漏えいする情報はありません
- **HTTPS のみ** — `Cache-Control: no-store` と `X-Content-Type-Options: nosniff` を付与
- **レート制限** — 1 IP あたり 10 回/分で、サービスの無料提供と悪用防止を両立
- **パスフレーズオプション** — PKCS#8 暗号化で秘密鍵を多層防御

本番環境では秘密鍵をオフラインで生成し、ご自身のマシンで管理してください — この API は開発・テスト・自動化ワークフロー向けに設計されています。

---

## FAQ

**秘密鍵は保存されますか?**
されません。鍵ペアはサーバーメモリ上で作成され、レスポンス返却後すぐに破棄されます。ディスク・データベース・ログへの書き込みは一切ありません。

**本当に無料ですか?**
はい — 登録不要、API キー不要、クレジットカード不要です。寛大なレート制限でこれを維持しています。

**本番用証明書にも安全ですか?**
この API は開発・テスト向けです。本番環境ではご自身のハードウェアで鍵を生成し、そこで管理してください。

**OpenSSL ではなくこれを使う理由は?**
利便性と自動化です:CI/CD パイプライン、スクリプト、社内ツールで curl 1 回 — OpenSSL の設定ファイルも、対話プロンプトも、フラグの暗記も不要です。

**どの認証局がこれらの CSR を受け入れますか?**
標準の PKCS#10 リクエストを受け入れるあらゆる CA:Let's Encrypt、DigiCert、Sectigo、GlobalSign、ZeroSSL、およびプライベート/社内 CA です。

---

## ライセンスとサポート

[MIT](LICENSE) © csr.plus

このプロジェクトは無料のオープンソースです。時間を節約できたら、[コーヒーをご馳走ください](https://ko-fi.com/csrplus) — API の運営を支えてくれます。

- ウェブサイト: [csr.plus](https://csr.plus)
- API ドキュメント: [csr.plus/docs/api](https://csr.plus/docs/api)

---

## csr.plus のすべての SSL ツール

登録不要・プライバシー最優先の無料 SSL/TLS ツールスイート — 13 言語対応:

| ツール | 説明 | リンク |
|---|---|---|
| **CSR ジェネレーター** | ブラウザ内で CSR と秘密鍵を生成 — RSA/ECDSA、SAN 対応 | [csr.plus](https://csr.plus) |
| **SSL 証明書チェッカー** | 任意ドメインの SSL/TLS 証明書を検査:発行者、有効期限カウントダウン、チェーン、SAN | [csr.plus/check](https://csr.plus/check) |
| **CSR & 証明書デコーダー** | 任意の CSR や証明書をデコード・検査:サブジェクト、鍵情報、拡張子 | [csr.plus/decoder](https://csr.plus/decoder) |
| **SSL 有効期限モニター** | 24 時間 365 日の証明書有効期限監視とメール通知 — 更新し忘れを防止 | [csr.plus/monitor](https://csr.plus/monitor) |
| **CSR 生成 API** | curl 1 回で CSR をプログラム的に生成 — 登録不要、API キー不要 | [csr.plus/docs/api](https://csr.plus/docs/api) |

すべてのツールは**永久無料**、**プライバシー最優先**(鍵は一切保存されません)、**English、中文、日本語、Deutsch、Français、Español** など 13 言語に対応しています。