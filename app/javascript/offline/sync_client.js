import * as database from "./database";
import * as device from "./device";

const SYNC_PATH = "/api/v1/offline/synchronizations";

// One pending mutation per client_uuid: edits consolidate while unsynced,
// the payload freezes once sent (RN-033).
export async function enqueue({ userId, deviceId, mutation }) {
  const db = await database.open({ userId, deviceId });
  const existing = await database.get(db, "outbox", mutation.client_uuid);
  let state = "queued";

  if (existing && existing.state === "unsynced") {
    const merged = mutation.values ? { ...existing.mutation, values: mutation.values } : mutation;
    await database.put(db, "outbox", { ...existing, mutation: merged });
    state = "consolidated";
  } else if (!existing) {
    await database.put(db, "outbox", {
      id: mutation.client_uuid,
      state: "unsynced",
      attempts: 0,
      mutation
    });
  } else {
    state = "busy";
  }

  db.close();

  return state;
}

export async function pending({ userId, deviceId }) {
  const db = await database.open({ userId, deviceId });
  const entries = await database.getAll(db, "outbox");
  const conflicts = await database.getAll(db, "conflicts");
  db.close();

  return { pending: entries.length, conflicts: conflicts.length };
}

export async function drain({ userId, deviceId, csrfToken }) {
  const db = await database.open({ userId, deviceId });
  const metadata = await database.metadata(db);
  const entries = (await database.getAll(db, "outbox")).filter((entry) => entry.state === "unsynced");

  if (entries.length === 0) {
    db.close();
    return { status: "empty" };
  }

  for (const entry of entries) {
    await database.put(db, "outbox", { ...entry, state: "syncing", frozen: entry.frozen || entry.mutation });
  }

  const response = await fetch(SYNC_PATH, {
    method: "POST",
    headers: {
      ...device.headers(metadata),
      "Content-Type": "application/json",
      "Accept": "application/json",
      "X-CSRF-Token": csrfToken
    },
    body: JSON.stringify({ device_id: metadata.device_id, mutations: entries.map((entry) => entry.mutation) })
  });

  if (!response.ok) {
    for (const entry of entries) {
      await database.put(db, "outbox", { ...entry, state: "unsynced", attempts: entry.attempts + 1 });
    }
    db.close();

    return { status: response.status === 401 ? "unauthenticated" : "failed", httpStatus: response.status };
  }

  const payload = await response.json();
  for (const result of payload.results) {
    await applyResult(db, result);
  }

  await database.putMetadata(db, "last_sync_at", new Date().toISOString());
  db.close();

  return { status: "done", results: payload.results };
}

export async function resolveConflict({ userId, deviceId, id, keep }) {
  const db = await database.open({ userId, deviceId });
  const conflict = await database.get(db, "conflicts", id);

  if (keep === "local" && conflict) {
    const baseLockVersion = conflict.server?.lock_version ?? 0;
    await database.put(db, "outbox", {
      id,
      state: "unsynced",
      attempts: 0,
      mutation: {
        ...conflict.local,
        client_mutation_id: crypto.randomUUID(),
        base_lock_version: baseLockVersion
      }
    });
  } else {
    await database.remove(db, "outbox", id);
  }

  await database.remove(db, "conflicts", id);
  db.close();
}

async function applyResult(db, result) {
  const entry = await database.get(db, "outbox", result.client_uuid);
  if (!entry) return;

  switch (result.status) {
    case "applied":
    case "duplicate":
      await updateLocalRecord(db, entry.mutation, result.lock_version);
      await database.remove(db, "outbox", entry.id);
      break;
    case "conflict":
      await database.put(db, "outbox", { ...entry, state: "conflict" });
      await database.put(db, "conflicts", {
        id: entry.id,
        local: entry.frozen,
        server: result.server_record,
        error: result.error
      });
      break;
    default:
      await database.put(db, "outbox", { ...entry, state: "rejected", error: result.error });
  }
}

async function updateLocalRecord(db, mutation, lockVersion) {
  if (mutation.action !== "create_daily_record" && mutation.action !== "update_daily_record") return;

  const resident = await database.get(db, "round_package", mutation.resident_uuid);
  if (!resident) return;

  await database.put(db, "round_package", {
    ...resident,
    daily_record: {
      client_uuid: mutation.client_uuid,
      lock_version: lockVersion,
      values: mutation.values
    }
  });
}
