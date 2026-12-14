import { Controller } from "@hotwired/stimulus"

// Renders a toast that auto-dismisses and can be closed manually.
export default class extends Controller {
  static targets = ["toast"]

  static values = { autotimeout: { type: Number, default: 4000 } }

  connect() {
    this.toastTargets.forEach((toast) => {
      const progress = toast.querySelector("[data-toast-target='progress']")
      if (progress) progress.style.animationDuration = `${this.autotimeoutValue}ms`
      toast._timeout = window.setTimeout(() => this.remove(toast), this.autotimeoutValue)
    })
  }

  disconnect() {
    this.toastTargets.forEach((toast) => window.clearTimeout(toast._timeout))
  }

  dismiss(event) {
    const toast = event.target.closest("[data-toast-target='toast']")
    if (toast) this.remove(toast)
  }

  remove(toast) {
    window.clearTimeout(toast._timeout)
    toast.classList.add("opacity-0", "translate-x-5")
    window.setTimeout(() => toast.remove(), 300)
  }
}
