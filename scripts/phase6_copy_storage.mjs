#!/usr/bin/env node
/**
 * Copia objetos del bucket InsForge exercises-media → Supabase exercises-media.
 * Requiere InsForge UP + SUPABASE_SERVICE_ROLE_KEY local (no commit).
 *
 * Env:
 *   INSFORGE_URL, INSFORGE_API_KEY
 *   SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY
 *   MEDIA_BUCKET (default exercises-media)
 */

const IF_URL = (process.env.INSFORGE_URL || "").replace(/\/$/, "");
const IF_KEY = process.env.INSFORGE_API_KEY;
const SB_URL = (process.env.SUPABASE_URL || "").replace(/\/$/, "");
const SB_KEY = process.env.SUPABASE_SERVICE_ROLE_KEY;
const BUCKET = process.env.MEDIA_BUCKET || "exercises-media";

if (!IF_URL || !IF_KEY || !SB_URL || !SB_KEY) {
  console.error("Faltan INSFORGE_URL/API_KEY o SUPABASE_URL/SERVICE_ROLE_KEY");
  process.exit(1);
}

async function listInsforgeKeys() {
  // Fallback: list via storage API if CLI dump no disponible.
  const res = await fetch(`${IF_URL}/api/storage/buckets/${BUCKET}/objects`, {
    headers: { Authorization: `Bearer ${IF_KEY}`, apikey: IF_KEY },
  });
  if (!res.ok) {
    throw new Error(`InsForge list objects ${res.status}: ${(await res.text()).slice(0, 400)}`);
  }
  const data = await res.json();
  const arr = Array.isArray(data) ? data : data?.objects ?? data?.data ?? [];
  return arr.map((o) => o.key || o.name || o.path).filter(Boolean);
}

async function downloadIf(key) {
  const res = await fetch(`${IF_URL}/api/storage/buckets/${BUCKET}/objects/${encodeURIComponent(key)}`, {
    headers: { Authorization: `Bearer ${IF_KEY}`, apikey: IF_KEY },
  });
  if (!res.ok) throw new Error(`download ${key}: ${res.status}`);
  const buf = Buffer.from(await res.arrayBuffer());
  const ct = res.headers.get("content-type") || "application/octet-stream";
  return { buf, ct };
}

async function uploadSb(key, buf, contentType) {
  const res = await fetch(`${SB_URL}/storage/v1/object/${BUCKET}/${key}`, {
    method: "POST",
    headers: {
      Authorization: `Bearer ${SB_KEY}`,
      apikey: SB_KEY,
      "Content-Type": contentType,
      "x-upsert": "true",
    },
    body: buf,
  });
  if (!res.ok) throw new Error(`upload ${key}: ${res.status} ${(await res.text()).slice(0, 200)}`);
}

const keys = await listInsforgeKeys();
console.log(`objects=${keys.length}`);
let ok = 0;
let fail = 0;
for (const key of keys) {
  try {
    const { buf, ct } = await downloadIf(key);
    await uploadSb(key, buf, ct);
    ok++;
    console.log("ok", key);
  } catch (e) {
    fail++;
    console.error("FAIL", key, e.message);
  }
}
console.log(JSON.stringify({ ok, fail, total: keys.length }));
process.exit(fail ? 2 : 0);
