#!/usr/bin/env node
/**
 * Crea auth.users en Supabase con los mismos UUIDs (Admin API).
 * NO commitear SUPABASE_SERVICE_ROLE_KEY.
 *
 * Uso:
 *   SUPABASE_URL=https://hgljsmvuckrqnaszwyck.supabase.co \
 *   SUPABASE_SERVICE_ROLE_KEY=... \
 *   node scripts/phase6_create_auth_users.mjs sql/migration_phase6/exports/users.json
 *
 * users.json: [ { "id": "<uuid>", "email": "...", "email_confirm": true, "user_metadata": {} } ]
 *
 * Passwords: NO se migran. Tras import, reset / magic link / olvidé contraseña.
 */

import { readFileSync } from "node:fs";
import { resolve } from "node:path";

const url = process.env.SUPABASE_URL;
const key = process.env.SUPABASE_SERVICE_ROLE_KEY;
const file = process.argv[2];

if (!url || !key) {
  console.error("Faltan SUPABASE_URL y/o SUPABASE_SERVICE_ROLE_KEY (env local, no repo).");
  process.exit(1);
}
if (!file) {
  console.error("Uso: node scripts/phase6_create_auth_users.mjs <users.json>");
  process.exit(1);
}

const users = JSON.parse(readFileSync(resolve(file), "utf8"));
if (!Array.isArray(users)) {
  console.error("users.json debe ser un array");
  process.exit(1);
}

const base = url.replace(/\/$/, "");
let ok = 0;
let skip = 0;
let fail = 0;

for (const u of users) {
  if (!u?.id || !u?.email) {
    console.warn("skip fila inválida", u);
    skip++;
    continue;
  }
  const body = {
    id: u.id,
    email: u.email,
    email_confirm: u.email_confirm !== false,
    user_metadata: u.user_metadata ?? {},
    app_metadata: u.app_metadata ?? {},
  };
  // Password aleatorio descartable: el usuario debe resetear.
  if (u.password) body.password = u.password;
  else body.password = `ResetMe_${u.id.slice(0, 8)}_${Date.now()}`;

  const res = await fetch(`${base}/auth/v1/admin/users`, {
    method: "POST",
    headers: {
      Authorization: `Bearer ${key}`,
      apikey: key,
      "Content-Type": "application/json",
    },
    body: JSON.stringify(body),
  });
  const text = await res.text();
  if (res.ok) {
    ok++;
    console.log("created", u.email, u.id);
  } else if (res.status === 422 && /already|exists/i.test(text)) {
    skip++;
    console.log("exists", u.email);
  } else {
    fail++;
    console.error("FAIL", u.email, res.status, text.slice(0, 300));
  }
}

console.log(JSON.stringify({ ok, skip, fail, total: users.length }));
process.exit(fail ? 2 : 0);
