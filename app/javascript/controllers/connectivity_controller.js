import { Controller } from "@hotwired/stimulus";

// navigator.onLine is only an indication of connectivity (RN-029).
export default class extends Controller {
  static targets = ["online", "offline"];

  connect() {
    this.refresh = this.refresh.bind(this);
    window.addEventListener("online", this.refresh);
    window.addEventListener("offline", this.refresh);
    this.refresh();
  }

  disconnect() {
    window.removeEventListener("online", this.refresh);
    window.removeEventListener("offline", this.refresh);
  }

  refresh() {
    const online = navigator.onLine;

    this.onlineTarget.classList.toggle("hidden", !online);
    this.offlineTarget.classList.toggle("hidden", online);
  }
}
