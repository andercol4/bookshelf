import { Controller } from "@hotwired/stimulus"

// Slide-out nav drawer on a <dialog>: showModal gives Esc-to-close and focus trapping.
export default class extends Controller {
  static targets = ["dialog"]

  connect() {
    // Otherwise Turbo caches the page with the drawer open and Back restores it half-open.
    this.closeBeforeCache = () => this.close()
    document.addEventListener("turbo:before-cache", this.closeBeforeCache)
  }

  disconnect() {
    document.removeEventListener("turbo:before-cache", this.closeBeforeCache)
  }

  open() {
    this.dialogTarget.showModal()
  }

  close() {
    this.dialogTarget.close()
  }

  // Clicks on the ::backdrop are reported on the dialog itself.
  closeOnBackdrop(event) {
    if (event.target === this.dialogTarget) this.close()
  }
}
