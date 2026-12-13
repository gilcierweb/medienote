const SCHEMA_VERSION = 1;
const STORE_NAMES = ["metadata", "round_package", "daily_record_drafts", "outbox", "conflicts"];
const KEYED_STORES = STORE_NAMES.filter((name) => name !== "metadata");

export class OfflineStorageError extends Error {
  constructor(code, cause) {
    super(code);
    this.name = "OfflineStorageError";
    this.code = code;
    this.cause = cause;
  }
}

export function isAvailable() {
  return typeof indexedDB !== "undefined";
}

export function databaseName({ userId, deviceId }) {
  return `medienote-${userId}-${deviceId}`;
}

export function open({ userId, deviceId }) {
  return new Promise((resolve, reject) => {
    if (!isAvailable()) {
      reject(new OfflineStorageError("unavailable"));
      return;
    }

    const request = indexedDB.open(databaseName({ userId, deviceId }), SCHEMA_VERSION);

    // Migration only creates missing stores: outbox and conflicts survive upgrades.
    request.onupgradeneeded = () => {
      const db = request.result;
      if (!db.objectStoreNames.contains("metadata")) {
        db.createObjectStore("metadata", { keyPath: "key" });
      }
      KEYED_STORES.forEach((name) => {
        if (!db.objectStoreNames.contains(name)) {
          db.createObjectStore(name, { keyPath: "id" });
        }
      });
    };
    request.onsuccess = () => resolve(request.result);
    request.onerror = () => reject(toStorageError(request.error));
    request.onblocked = () => reject(new OfflineStorageError("blocked"));
  });
}

export async function listDatabaseNames({ userId }) {
  if (!indexedDB.databases) return [];

  const prefix = `medienote-${userId}-`;
  const databases = await indexedDB.databases();

  return databases.map((database) => database.name).filter((name) => name?.startsWith(prefix));
}

export function get(db, storeName, key) {
  return requestResult(db.transaction(storeName, "readonly").objectStore(storeName).get(key));
}

export function getAll(db, storeName) {
  return requestResult(db.transaction(storeName, "readonly").objectStore(storeName).getAll());
}

export function put(db, storeName, value) {
  return requestResult(db.transaction(storeName, "readwrite").objectStore(storeName).put(value));
}

export function remove(db, storeName, key) {
  return requestResult(db.transaction(storeName, "readwrite").objectStore(storeName).delete(key));
}

export async function clear(db, storeNames = STORE_NAMES) {
  await Promise.all(storeNames.map((storeName) => requestResult(db.transaction(storeName, "readwrite").objectStore(storeName).clear())));
}

export async function putMetadata(db, key, value) {
  return put(db, "metadata", { key, value });
}

export async function getMetadata(db, key) {
  const entry = await get(db, "metadata", key);

  return entry?.value;
}

export async function metadata(db) {
  const entries = await getAll(db, "metadata");

  return Object.fromEntries(entries.map(({ key, value }) => [key, value]));
}

// Expiration drops the round package only: unsent mutations stay in the outbox (RN-030).
export async function expireIfNeeded(db, now = Date.now()) {
  const expiresAt = await getMetadata(db, "expires_at");
  if (!expiresAt || new Date(expiresAt).getTime() > now) return false;

  await clear(db, ["round_package"]);
  await putMetadata(db, "expired_at", new Date(now).toISOString());

  return true;
}

export function deleteDatabase({ userId, deviceId }) {
  return new Promise((resolve) => {
    const request = indexedDB.deleteDatabase(databaseName({ userId, deviceId }));
    request.onsuccess = () => resolve(true);
    request.onerror = () => resolve(false);
    request.onblocked = () => resolve(false);
  });
}

function requestResult(request) {
  return new Promise((resolve, reject) => {
    request.onsuccess = () => resolve(request.result);
    request.onerror = () => reject(toStorageError(request.error));
    request.transaction.onabort = () => reject(toStorageError(request.transaction.error));
  });
}

function toStorageError(error) {
  const code = error?.name === "QuotaExceededError" ? "quota_exceeded" : "storage_failed";

  return new OfflineStorageError(code, error);
}
