# CSR Generator API — 一条 curl 命令生成证书签名请求 (CSR)

[![API 状态](https://img.shields.io/badge/API-Online-brightgreen)](https://csr.plus/docs/api)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![ko-fi](https://img.shields.io/badge/Buy%20me%20a%20coffee-ko--fi-ff5e5b)](https://ko-fi.com/csrplus)

**语言:** [English](README.md) · [中文](README.zh-CN.md) · [日本語](README.ja.md) · [Deutsch](README.de.md) · [Français](README.fr.md) · [Español](README.es.md)

---

面向开发者的免费 CSR 生成 API。只需一条 `curl` 命令即可生成证书签名请求 (CSR) 和对应的私钥 —— **无需注册、无需 API Key、无需账号**。不必再死记 OpenSSL 参数,几秒钟就能获得符合标准的 CSR,适用于任何证书颁发机构(Let's Encrypt、DigiCert、Sectigo、GlobalSign 或内部 CA)。

- **免费且基础功能无限制** — 无需注册,无需 API Key,无需信用卡
- **隐私优先** — 私钥在内存中生成并立即销毁,绝不存储、绝不记录日志
- **支持 RSA 与 ECDSA** — 2048/3072/4096 位 RSA 或 P-256/P-384 ECDSA
- **支持口令保护** — 可选择在离开服务器前对私钥进行 PKCS#8 加密

> ⚠️ **仅供开发与测试使用。** 与其他在线 CSR 服务一样,API 在服务器上生成密钥。生产环境的证书请离线生成密钥,并保存在你自己的硬件上。这里生成的私钥不会存储在任何地方——但生产环境的密钥应该保存在你自己的机器上。

---

## 快速开始

```bash
curl -X POST https://csr.plus/api/generate \
  -H "Content-Type: application/json" \
  -d '{"common_name": "example.com"}'
```

就这样。你会以 JSON 形式收到 CSR 和私钥,可直接粘贴到 CA 的申请表单中。

```json
{
  "csr": "-----BEGIN CERTIFICATE REQUEST-----\nMIIB...",
  "private_key": "-----BEGIN PRIVATE KEY-----\nMIIE...",
  "algorithm": "RSA-2048",
  "created_at": "2026-08-15T10:00:00Z"
}
```

## 示例

### Shell (curl + jq)

```bash
# 生成并保存到文件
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

### 使用 OpenSSL 校验 CSR

```bash
openssl req -noout -text -verify -in example.com.csr
```

你应该会看到 `verify OK` 以及你提交的主题字段。

---

## API 参考

### `POST /api/generate`

生成证书签名请求和对应的私钥。请求和响应均为 JSON;所有操作均通过 HTTPS 进行,并带有 `Cache-Control: no-store`。

### 请求体

| 字段 | 类型 | 必填 | 说明 |
|---|---|---|---|
| `common_name` | string | ✅ | 主域名或身份标识,例如 `example.com` 或 `*.example.com` |
| `sans` | string 数组 | ❌ | 主题备用名称 (SAN),例如 `["www.example.com", "api.example.com"]` |
| `organization` | string | ❌ | 组织 (O)。OV/EV 证书需要 |
| `org_unit` | string | ❌ | 组织单位 (OU) |
| `country` | string | ❌ | 两位国家代码 (ISO 3166-1),例如 `US` |
| `state` | string | ❌ | 省/州 |
| `locality` | string | ❌ | 城市 |
| `email` | string | ❌ | 联系邮箱 |
| `key_type` | string | ❌ | `rsa`(默认)或 `ecdsa` |
| `key_size` | string | ❌ | RSA: `2048`(默认)/ `3072` / `4096`;ECDSA: `P-256`(默认)/ `P-384` |
| `passphrase` | string | ❌ | 设置后,私钥将以 PKCS#8 加密形式返回 |

### 响应 200

| 字段 | 说明 |
|---|---|
| `csr` | PEM 编码的证书签名请求 |
| `private_key` | PEM 编码的私钥(设置了 `passphrase` 则为加密形式) |
| `algorithm` | 例如 `RSA-2048`、`ECDSA-P-256` |
| `created_at` | ISO 8601 时间戳 |

### 错误码

| 状态码 | 场景 |
|---|---|
| `400` | 参数缺失/非法(例如缺少 `common_name`、`key_size` 不支持) |
| `405` | 请求方法不允许(仅支持 `POST`) |
| `413` | 请求体过大(例如 `sans` 数组超限) |
| `429` | 触发限流(每个 IP 10 次/分钟)。请按 `Retry-After` 响应头等待后重试 |
| `500` | 服务器错误 — 响应体包含错误 ID,便于联系支持 |

---

## 隐私与安全

- **零存储** — 密钥对在服务器内存中生成,响应发送后立即销毁
- **零日志** — 生成过程从不写入日志,无可泄露内容
- **仅 HTTPS** — 并带有 `Cache-Control: no-store` 和 `X-Content-Type-Options: nosniff`
- **限流保护** — 每个 IP 10 次/分钟,保证服务免费且防滥用
- **口令加密选项** — 对私钥进行 PKCS#8 加密,纵深防御

生产环境请在自己的机器上离线生成私钥——此 API 专为开发、测试和自动化工作流设计。

---

## 常见问题 (FAQ)

**私钥会被存储吗?**
不会。密钥对在服务器内存中创建,响应返回后立即销毁。不会写入磁盘、数据库或日志。

**真的是免费的吗?**
是的 — 无需注册、无需 API Key、无需信用卡。合理的限流策略保证了这一点。

**生产环境的证书用这个安全吗?**
此 API 用于开发与测试。生产环境请在自有硬件上生成密钥并妥善保管。

**为什么不用 OpenSSL,而用它?**
便捷与自动化:在 CI/CD 流水线、脚本或内部工具中一条 curl 即可 —— 无需 OpenSSL 配置文件、无需交互式提示、无需记忆参数。

**哪些证书颁发机构接受这些 CSR?**
任何接受标准 PKCS#10 请求的 CA:Let's Encrypt、DigiCert、Sectigo、GlobalSign、ZeroSSL 以及私有/内部 CA。

---

## 许可证与支持

[MIT](LICENSE) © csr.plus

本项目免费开源。如果它为你节省了时间,[请我们喝杯咖啡](https://ko-fi.com/csrplus) —— 这将帮助 API 持续运行。

- 官网: [csr.plus](https://csr.plus)
- API 文档: [csr.plus/docs/api](https://csr.plus/docs/api)

---

## csr.plus 全部 SSL 工具

免费、隐私优先的 SSL/TLS 工具全家桶 —— 无需注册,支持 13 种语言:

| 工具 | 说明 | 链接 |
|---|---|---|
| **CSR 生成器** | 在浏览器中生成证书签名请求和私钥 —— 支持 RSA/ECDSA、SAN | [csr.plus](https://csr.plus) |
| **SSL 证书检查器** | 检查任意域名的 SSL/TLS 证书:颁发者、到期倒计时、证书链、SAN | [csr.plus/check](https://csr.plus/check) |
| **CSR 与证书解码器** | 解码并检查任意 CSR 或证书:主题、密钥信息、扩展 | [csr.plus/decoder](https://csr.plus/decoder) |
| **SSL 到期监控** | 7×24 小时证书到期监控与邮件提醒 —— 再也不会错过续期 | [csr.plus/monitor](https://csr.plus/monitor) |
| **CSR 生成 API** | 一条 curl 命令程序化生成 CSR —— 无需注册,无需 API Key | [csr.plus/docs/api](https://csr.plus/docs/api) |

所有工具**永久免费**,坚持**隐私优先**(密钥绝不存储),支持 **English、中文、日本語、Deutsch、Français、Español** 等多种语言。