import { Controller } from "@hotwired/stimulus"

const MODES = ["system", "light", "dark"]

// Cycles System -> Light -> Dark; the CSS palette switches on <html data-theme>.
export default class extends Controller {
  connect() {
    this.apply(localStorage.getItem("theme") || "system")
  }

  cycle() {
    const mode = MODES[(MODES.indexOf(this.mode) + 1) % MODES.length]
    localStorage.setItem("theme", mode)
    this.apply(mode)
  }

  apply(mode) {
    this.mode = MODES.includes(mode) ? mode : "system"
    document.documentElement.dataset.theme = this.mode
    this.element.textContent = `Theme: ${this.mode[0].toUpperCase()}${this.mode.slice(1)}`
  }
}
