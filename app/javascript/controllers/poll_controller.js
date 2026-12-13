import { Controller } from "@hotwired/stimulus"

// Reloads its Turbo Frame after an interval until the frame content stops polling.
export default class extends Controller {
  static values = { interval: { type: Number, default: 3000 } }

  connect() {
    this.timeout = setTimeout(() => this.reload(), this.intervalValue)
  }

  disconnect() {
    clearTimeout(this.timeout)
  }

  reload() {
    const frame = this.element.closest("turbo-frame")
    if (!frame) return

    const url = new URL(frame.src || window.location.href, window.location.origin)
    url.searchParams.set("poll", Date.now().toString())
    frame.src = url.toString()
  }
}
