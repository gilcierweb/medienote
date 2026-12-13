import * as database from "./database";

// The server stores only the digest; the secret never leaves this browser again.
export async function enable({ userId, csrfToken }) {
  if (!database.isAvailable()) throw new database.OfflineStorageError("unavailable");

  const deviceId = crypto.randomUUID();
  const secret = randomSecret();
  const response = await fetch("/devices", {
    method: "POST",
    headers: {
      "Content-Type": "application/json",
      "Accept": "application/json",
      "X-CSRF-Token": csrfToken
    },
    body: JSON.stringify({ device: { device_id: deviceId, secret } })
  });

  if (!response.ok) throw new Error("device_registration_failed");

  const payload = await response.json();
  const db = await database.open({ userId, deviceId });

  await database.putMetadata(db, "device_id", deviceId);
  await database.putMetadata(db, "device_secret", secret);
  await database.putMetadata(db, "expires_at", payload.expires_at);
  db.close();

  return { deviceId, secret, expiresAt: payload.expires_at };
}

export async function current({ userId }) {
  const names = await database.listDatabaseNames({ userId });
  if (names.length === 0) return null;

  const db = await database.open({ userId, deviceId: names[0].replace(`medienote-${userId}-`, "") });
  await database.expireIfNeeded(db);
  const entries = await database.metadata(db);
  db.close();

  return entries.device_secret ? entries : null;
}

export async function pendingCount({ userId }) {
  const names = await database.listDatabaseNames({ userId });
  let count = 0;

  for (const name of names) {
    const db = await database.open({ userId, deviceId: name.replace(`medienote-${userId}-`, "") });
    count += (await database.getAll(db, "outbox")).length;
    db.close();
  }

  return count;
}

export function headers(metadata) {
  return { "X-Device-Id": metadata.device_id, "X-Device-Secret": metadata.device_secret };
}

export async function forget({ userId }) {
  const names = await database.listDatabaseNames({ userId });

  for (const name of names) {
    const deviceId = name.replace(`medienote-${userId}-`, "");
    const deleted = await database.deleteDatabase({ userId, deviceId });

    // Another controller instance may still hold the connection open.
    if (!deleted) {
      const db = await database.open({ userId, deviceId });
      await database.clear(db);
      db.close();
    }
  }
}

function randomSecret() {
  const bytes = crypto.getRandomValues(new Uint8Array(32));

  return Array.from(bytes, (byte) => byte.toString(16).padStart(2, "0")).join("");
}
