import { Controller } from "@hotwired/stimulus"

// Toggles light/dark. The starting theme (saved choice, else the OS setting)
// is set on <html data-theme> by the inline script in the layout's <head>.
export default class extends Controller {
  connect() {
    this.render()
  }

  toggle() {
    const theme = this.theme === "dark" ? "light" : "dark"
    localStorage.setItem("theme", theme)
    document.documentElement.dataset.theme = theme
    this.render()
  }

  get theme() {
    return document.documentElement.dataset.theme
  }

  render() {
    this.element.textContent = this.theme === "dark" ? "Theme: Dark" : "Theme: Light"
  }
}
