import { Controller } from "@hotwired/stimulus"

// Bibliothèque : un clic sur une pièce à plusieurs versions déplie ses versions sous sa ligne,
// un second clic les replie. Un clic sur un lien de la ligne (le mail source) ne déplie rien.
export default class extends Controller {
  static targets = ["button", "panel"]

  toggle(event) {
    if (event?.target.closest("a")) return

    const open = this.panelTarget.hidden
    this.panelTarget.hidden = !open
    this.buttonTarget.setAttribute("aria-expanded", String(open))
    this.element.classList.toggle("lib-piece--open", open)
  }
}
