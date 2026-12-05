import { Controller } from "@hotwired/stimulus"

// Toggles light/dark. The starting theme (saved choice, else the OS setting)
// is set on <html data-theme> by the inline script in the layout's <head>.
// The layout has a switch in the header and one in the phone drawer, so a
// toggle announces theme:changed and every switch re-renders.
export default class extends Controller {
  connect() {
    this.render()
  }

  toggle() {
    const theme = this.theme === "dark" ? "light" : "dark"
    localStorage.setItem("theme", theme)
    document.documentElement.dataset.theme = theme
    this.dispatch("changed", { target: window })
  }

  get theme() {
    return document.documentElement.dataset.theme
  }

  render() {
    this.element.setAttribute("aria-checked", this.theme === "dark")
  }
}
