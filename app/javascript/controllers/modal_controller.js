import { Controller } from "@hotwired/stimulus"
import { Turbo } from "@hotwired/turbo-rails"

// Fenêtre (<dialog>) chargée dans le Turbo Frame « modal » : elle s'ouvre à son arrivée.
// À sa fermeture (bouton, Annuler, touche Échap), le cadre est vidé pour qu'un nouveau clic
// recharge le formulaire. Ouverte directement par son adresse, elle ramène à la Timeline.
export default class extends Controller {
  static values = { returnUrl: String }

  connect() {
    if (!this.element.open) this.element.showModal()
  }

  close(event) {
    event?.preventDefault()
    this.element.close()
  }

  clear() {
    const frame = this.element.closest("turbo-frame")
    if (frame?.hasAttribute("src")) {
      frame.removeAttribute("src")
      frame.innerHTML = ""
    } else if (this.hasReturnUrlValue) {
      Turbo.visit(this.returnUrlValue)
    }
  }
}
