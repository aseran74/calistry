/**
 * Importa filas public.* a calistry vía PostgREST (service_role) en orden FK-safe.
 *
 * Env:
 *   SUPABASE_URL
 *   SUPABASE_SERVICE_ROLE_KEY
 *   PHASE6_EXPORT_JSON  (default: último export o path explícito)
 *
 * Espera un JSON:
 *   { "users": [...], "exercises": [...], ... }
 * o el formato del CLI `db export --format json` (se normaliza si es array de tablas).
 *
 * Alternativa sin service_role: partir el export en INSERTs y pegarlos en
 * MCP execute_sql por lotes (ver README).
 */
import { readFileSync } from "node:fs";
import { resolve } from "node:path";

const url = process.env.SUPABASE_URL;
const key = process.env.SUPABASE_SERVICE_ROLE_KEY;
const exportPath = process.env.PHASE6_EXPORT_JSON;

if (!url || !key) {
  console.error("Faltan SUPABASE_URL / SUPABASE_SERVICE_ROLE_KEY");
  process.exit(1);
}
if (!exportPath) {
  console.error("Define PHASE6_EXPORT_JSON=ruta/al/export.json");
  process.exit(1);
}

const ORDER = [
  "users",
  "exercises",
  "routines",
  "routine_exercises",
  "teacher_applications",
  "teacher_follows",
  "teacher_likes",
  "teacher_groups",
  "teacher_group_members",
  "teacher_student_links",
  "conversations",
  "conversation_participants",
  "messages",
  "group_conversations",
  "group_conversation_participants",
  "group_messages",
  "live_classes",
  "live_class_participants",
  "live_class_chat_messages",
  "routine_assignments",
  "exercise_submissions",
  "user_favorites",
  "user_progress",
  "planning_slots",
  "admin_logs",
];

const raw = JSON.parse(readFileSync(resolve(exportPath), "utf8"));
const tables = normalizeExport(raw);

const summary = {};

for (const name of ORDER) {
  const rows = tables[name];
  if (!rows || !rows.length) {
    summary[name] = 0;
    continue;
  }
  // Upsert por PK id cuando exista
  const chunkSize = 200;
  let inserted = 0;
  for (let i = 0; i < rows.length; i += chunkSize) {
    const chunk = rows.slice(i, i + chunkSize);
    const res = await fetch(`${url}/rest/v1/${name}?on_conflict=id`, {
      method: "POST",
      headers: {
        Authorization: `Bearer ${key}`,
        apikey: key,
        "Content-Type": "application/json",
        Prefer: "resolution=merge-duplicates,return=minimal",
      },
      body: JSON.stringify(chunk),
    });
    if (!res.ok) {
      const err = await res.text();
      console.error(`FAIL ${name} offset=${i}`, res.status, err);
      process.exit(2);
    }
    inserted += chunk.length;
  }
  summary[name] = inserted;
  console.log(`${name}: ${inserted}`);
}

console.log(JSON.stringify({ imported: summary }, null, 2));

function normalizeExport(raw) {
  if (raw && typeof raw === "object" && !Array.isArray(raw)) {
    // { users: [...], ... } o { tables: { users: [...] } }
    if (raw.tables && typeof raw.tables === "object") return raw.tables;
    return raw;
  }
  throw new Error("Formato de export no reconocido; usa { table: rows[] }");
}
