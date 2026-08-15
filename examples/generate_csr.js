#!/usr/bin/env node
/**
 * Generate a CSR and private key via the csr.plus API (Node.js 18+).
 *
 * Usage:
 *   node generate_csr.js example.com --sans www.example.com api.example.com
 */

const fs = require("fs");
const path = require("path");

const API_URL = "https://csr.plus/api/generate";

function parseArgs(argv) {
  const args = { sans: [], _: [] };
  let i = 0;
  while (i < argv.length) {
    const a = argv[i];
    if (a === "--sans") {
      while (i + 1 < argv.length && !argv[i + 1].startsWith("--")) {
        args.sans.push(argv[++i]);
      }
    } else if (a.startsWith("--")) {
      args[a.slice(2).replace(/-/g, "_")] = argv[++i];
    } else {
      args._.push(a);
    }
    i++;
  }
  return args;
}

async function main() {
  const args = parseArgs(process.argv.slice(2));
  const commonName = args._[0];
  if (!commonName) {
    console.error("Usage: node generate_csr.js example.com [--sans www.example.com]");
    process.exit(1);
  }

  const payload = { common_name: commonName };
  for (const key of [
    "organization", "org_unit", "country", "state", "locality",
    "email", "key_type", "key_size", "passphrase",
  ]) {
    if (args[key]) payload[key] = args[key];
  }
  if (args.sans.length > 0) payload.sans = args.sans;

  const res = await fetch(API_URL, {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify(payload),
  });
  if (!res.ok) {
    const body = await res.text();
    console.error(`API error ${res.status}: ${body}`);
    process.exit(1);
  }
  const { csr, private_key } = await res.json();

  fs.writeFileSync(path.join(process.cwd(), `${commonName}.csr`), csr);
  fs.writeFileSync(path.join(process.cwd(), `${commonName}.key`), private_key, { mode: 0o600 });
  console.log(`Wrote ${commonName}.csr and ${commonName}.key`);
}

main().catch((err) => {
  console.error(err);
  process.exit(1);
});