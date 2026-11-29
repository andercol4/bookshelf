import { Controller } from "@hotwired/stimulus"

// Connects to data-controller="modal" on a <dialog> loaded into the "modal" turbo frame
export default class extends Controller {
  connect() {
    this.element.showModal()
  }

  close() {
    this.element.close()
  }

  // Runs on Cancel and Esc: empty the frame so the dialog is removed, not just hidden.
  closed() {
    this.element.closest("turbo-frame")?.replaceChildren()
  }
}
