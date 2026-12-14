import { Controller } from "@hotwired/stimulus"

// Toggles the DaisyUI/FlyonUI theme on <html> and remembers it.
export default class extends Controller {
  static targets = ["sun", "moon"]

  connect() {
    this.apply()
  }

  toggle() {
    const next = document.documentElement.dataset.theme === "dark" ? "light" : "dark"
    document.documentElement.dataset.theme = next
    localStorage.setItem("theme", next)
    this.apply()
  }

  apply() {
    const dark = document.documentElement.dataset.theme === "dark"
    this.sunTarget.classList.toggle("hidden", dark)
    this.moonTarget.classList.toggle("hidden", !dark)
    this.element.setAttribute("aria-pressed", dark)
  }
}
