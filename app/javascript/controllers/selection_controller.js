import { Controller } from "@hotwired/stimulus"

// Données brutes (#165) : cases à cocher pour choisir des mails à effacer. La case d'en-tête coche ou décoche
// tous les mails affichés ; le bouton dit combien sont choisis et reste inactif tant qu'aucun ne l'est.
export default class extends Controller {
  static targets = ["item", "all", "count", "submit"]

  connect() {
    this.update()
  }

  toggleAll() {
    this.itemTargets.forEach((item) => { item.checked = this.allTarget.checked })
    this.update()
  }

  update() {
    const count = this.itemTargets.filter((item) => item.checked).length
    if (this.hasAllTarget) {
      this.allTarget.checked = count > 0 && count === this.itemTargets.length
      this.allTarget.indeterminate = count > 0 && count < this.itemTargets.length
    }
    if (this.hasCountTarget) this.countTarget.textContent = count > 0 ? ` (${count})` : ""
    if (this.hasSubmitTarget) this.submitTarget.disabled = count === 0
  }
}
