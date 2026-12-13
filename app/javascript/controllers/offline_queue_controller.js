import { Controller } from "@hotwired/stimulus";
import * as database from "../offline/database";
import * as device from "../offline/device";
import * as syncClient from "../offline/sync_client";

export default class extends Controller {
  static values = {
    userId: Number,
    activeDeviceIds: Array,
    texts: Object
  };
  static targets = ["status", "enable", "pending", "conflicts"];

  async connect() {
    if (!database.isAvailable()) {
      this.report(this.textsValue.unavailable, true);
      return;
    }

    if (this.hasEnableTarget) this.enableTarget.disabled = false;
    this.dropRevokedDevice();
    this.refreshQueue();
  }

  async enableDevice() {
    try {
      await device.enable({ userId: this.userIdValue, csrfToken: csrfToken() });
      this.report(this.textsValue.enabled, false);
    } catch (error) {
      this.report(error.code === "unavailable" ? this.textsValue.unavailable : this.textsValue.enable_error, true);
    }
  }

  async logout(event) {
    event.preventDefault();
    const form = this.element.closest("form");

    try {
      const pending = await device.pendingCount({ userId: this.userIdValue });
      if (pending > 0 && !window.confirm(this.textsValue.pending_confirm)) return;

      await device.forget({ userId: this.userIdValue });
      form.requestSubmit();
    } catch {
      this.report(this.textsValue.enable_error, true);
    }
  }

  // A draft is not a saved record until the server confirms it (RN-019).
  async submit(event) {
    if (navigator.onLine) return;

    const form = this.element;
    const action = form.querySelector("[name=offline_action]")?.value;
    if (!["create_daily_record", "create_medication_administration"].includes(action)) return;

    event.preventDefault();

    try {
      const metadata = await device.current({ userId: this.userIdValue });
      if (!metadata) {
        this.report(this.textsValue.no_device, true);
        return;
      }

      const data = new FormData(form);
      const mutation = action === "create_daily_record" ? mutationFrom(data) : administrationMutationFrom(data);
      const state = await syncClient.enqueue({ userId: this.userIdValue, deviceId: metadata.device_id, mutation });

      form.querySelector("[name=offline_client_uuid]").value = mutation.client_uuid;
      form.querySelector("[name=offline_client_mutation_id]").value = mutation.client_mutation_id;
      this.report(state === "busy" ? this.textsValue.enable_error : this.textsValue.saved, state === "busy");
      this.refreshQueue();
    } catch (error) {
      this.report(error.code === "unavailable" ? this.textsValue.unavailable : this.textsValue.enable_error, true);
    }
  }

  async syncNow() {
    try {
      const metadata = await device.current({ userId: this.userIdValue });
      if (!metadata) {
        this.report(this.textsValue.no_device, true);
        return;
      }

      const outcome = await syncClient.drain({ userId: this.userIdValue, deviceId: metadata.device_id, csrfToken: csrfToken() });
      if (outcome.status === "unauthenticated") {
        this.report(this.textsValue.session_expired, true);
      } else if (outcome.status === "failed") {
        this.report(this.textsValue.sync_failed, true);
      } else if (outcome.status === "done") {
        this.report(this.textsValue.synced, false);
      }

      this.refreshQueue();
    } catch (error) {
      this.report(error.code === "unavailable" ? this.textsValue.unavailable : this.textsValue.enable_error, true);
    }
  }

  async resolveConflict(event) {
    const { id, keep } = event.params;

    try {
      const metadata = await device.current({ userId: this.userIdValue });
      await syncClient.resolveConflict({ userId: this.userIdValue, deviceId: metadata.device_id, id, keep });
      this.refreshQueue();
    } catch {
      this.report(this.textsValue.enable_error, true);
    }
  }

  async refreshQueue() {
    if (!this.hasPendingTarget && !this.hasConflictsTarget) return;

    try {
      const metadata = await device.current({ userId: this.userIdValue });
      if (!metadata) return;

      const counts = await syncClient.pending({ userId: this.userIdValue, deviceId: metadata.device_id });
      if (this.hasPendingTarget) this.pendingTarget.textContent = `${this.textsValue.pending} ${counts.pending}`;
      if (this.hasConflictsTarget) await this.renderConflicts(metadata);
    } catch {
      // The page works online without local storage.
    }
  }

  async renderConflicts(metadata) {
    const db = await database.open({ userId: this.userIdValue, deviceId: metadata.device_id });
    const conflicts = await database.getAll(db, "conflicts");
    db.close();

    this.conflictsTarget.replaceChildren();
    conflicts.forEach((conflict) => {
      const item = document.createElement("li");
      item.className = "my-2 rounded border border-warning p-2 text-sm";
      item.append(`${this.textsValue.conflicts} `);
      const local = document.createElement("pre");
      local.className = "whitespace-pre-wrap";
      local.textContent = `Local: ${JSON.stringify(conflict.local?.values)}`;
      const server = document.createElement("pre");
      server.className = "whitespace-pre-wrap";
      server.textContent = `Servidor: ${JSON.stringify(conflict.server?.values)}`;
      const keepServer = this.conflictButton(conflict.id, "server", this.textsValue.keep_server);
      const retryLocal = this.conflictButton(conflict.id, "local", this.textsValue.retry_local);
      item.append(local, server, keepServer, retryLocal);
      this.conflictsTarget.append(item);
    });
  }

  conflictButton(id, keep, label) {
    const button = document.createElement("button");
    button.type = "button";
    button.className = "btn btn-sm btn-secondary mr-2 mt-2";
    button.textContent = label;
    button.addEventListener("click", () => this.resolveConflict({ params: { id, keep } }));

    return button;
  }

  // Remote revocation is effective on the next online visit (RN-030).
  async dropRevokedDevice() {
    if (!this.hasActiveDeviceIdsValue) return;

    const local = await device.current({ userId: this.userIdValue });
    if (!local || this.activeDeviceIdsValue.includes(local.device_id)) return;

    await device.forget({ userId: this.userIdValue });
  }

  report(message, error) {
    if (!message) return;

    if (!this.hasStatusTarget) {
      this.dispatch("report", { detail: { message, error } });
      return;
    }

    this.statusTarget.textContent = message;
    this.statusTarget.classList.toggle("text-error", error);
    this.statusTarget.classList.toggle("text-success", !error);
  }

  showReport(event) {
    const { message, error } = event.detail;

    this.statusTarget.textContent = message;
    this.statusTarget.classList.toggle("text-error", error);
    this.statusTarget.classList.toggle("text-success", !error);
  }
}

function mutationFrom(data) {
  const values = {
    status: data.get("commit") === "complete" ? "completed" : "draft",
    incidents: []
  };

  ["appetite_status", "hydration_status", "hygiene_status", "sleep_status", "mood_status", "elimination_status"].forEach((field) => {
    values[field] = data.get(`daily_record[${field}]`);
  });

  const diaperCount = data.get("daily_record[diaper_count]");
  values.diaper_count = diaperCount ? Number(diaperCount) : null;
  values.general_notes = data.get("daily_record[general_notes]") || null;

  const completed = values.status === "completed";
  const clientUuid = data.get("offline_client_uuid") || crypto.randomUUID();

  return {
    client_mutation_id: data.get("offline_client_mutation_id") || crypto.randomUUID(),
    action: "create_daily_record",
    resident_uuid: data.get("offline_resident_uuid"),
    client_uuid: clientUuid,
    recorded_on: data.get("offline_recorded_on"),
    client_created_at: new Date().toISOString(),
    client_completed_at: completed ? new Date().toISOString() : null,
    values
  };
}

function administrationMutationFrom(data) {
  return {
    client_mutation_id: data.get("offline_client_mutation_id") || crypto.randomUUID(),
    action: "create_medication_administration",
    resident_uuid: data.get("offline_resident_uuid"),
    client_uuid: data.get("offline_client_uuid") || crypto.randomUUID(),
    medication_prescription_uuid: data.get("offline_medication_prescription_uuid"),
    scheduled_at: new Date(data.get("medication_administration[scheduled_at]")).toISOString(),
    administered_at: new Date(data.get("medication_administration[administered_at]")).toISOString(),
    status: data.get("medication_administration[status]"),
    reason: data.get("medication_administration[reason]") || null
  };
}

function csrfToken() {
  return document.querySelector('meta[name="csrf-token"]')?.content;
}
