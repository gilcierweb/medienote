import { Controller } from "@hotwired/stimulus";
import * as database from "../offline/database";
import * as device from "../offline/device";

export default class extends Controller {
  static values = {
    userId: Number,
    activeDeviceIds: Array,
    successText: String,
    errorText: String,
    unavailableText: String,
    pendingConfirmText: String
  };
  static targets = ["status", "enable"];

  async connect() {
    if (!database.isAvailable()) {
      this.report(this.unavailableTextValue, true);
      return;
    }

    if (this.hasEnableTarget) this.enableTarget.disabled = false;
    this.dropRevokedDevice();
  }

  async enableDevice() {
    try {
      await device.enable({ userId: this.userIdValue, csrfToken: csrfToken() });
      this.report(this.successTextValue, false);
    } catch (error) {
      this.report(error.code === "unavailable" ? this.unavailableTextValue : this.errorTextValue, true);
    }
  }

  async logout(event) {
    event.preventDefault();
    const form = this.element.closest("form");

    try {
      const pending = await device.pendingCount({ userId: this.userIdValue });
      if (pending > 0 && !window.confirm(this.pendingConfirmTextValue)) return;

      await device.forget({ userId: this.userIdValue });
      form.requestSubmit();
    } catch {
      this.report(this.errorTextValue, true);
    }
  }

  // Remote revocation is effective on the next online visit (RN-030).
  async dropRevokedDevice() {
    if (!this.hasActiveDeviceIdsValue) return;

    const local = await device.current({ userId: this.userIdValue });
    if (!local || this.activeDeviceIdsValue.includes(local.device_id)) return;

    await device.forget({ userId: this.userIdValue });
  }

  report(message, error) {
    if (!this.hasStatusTarget) return;

    this.statusTarget.textContent = message;
    this.statusTarget.classList.toggle("text-error", error);
    this.statusTarget.classList.toggle("text-success", !error);
  }
}

function csrfToken() {
  return document.querySelector('meta[name="csrf-token"]')?.content;
}
