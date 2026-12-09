import { Controller } from "@hotwired/stimulus"
import { Turbo } from "@hotwired/turbo-rails"

// Fenêtre (<dialog>) chargée dans le Turbo Frame « modal » : elle s'ouvre à son arrivée.
// À sa fermeture (bouton, Annuler, touche Échap), le cadre est vidé pour qu'un nouveau clic
// recharge le formulaire. Ouverte directement par son adresse, elle ramène à la Timeline.
//
// Panneau latéral (projects/layout/_side_panel) : le panneau part du bord gauche des onglets, qu'il
// masque, jusqu'au bord droit de l'écran ; le bouton rond qui le ferme se place à sa gauche, centré sur
// la barre du haut. Un clic hors du panneau le ferme ; le titre se réduit quand le contenu défile.
export default class extends Controller {
  static values = { returnUrl: String }
  static targets = ["sheet", "closer"]

  connect() {
    this.place()
    if (!this.element.open) this.element.showModal()
  }

  close(event) {
    event?.preventDefault()
    this.element.close()
  }

  // Un clic sur le <dialog> lui-même, c'est-à-dire hors du panneau et du bouton, ferme le panneau
  dismiss(event) {
    if (this.hasSheetTarget && event.target === this.element) this.close()
  }

  // Le panneau s'aligne sur le bord gauche des onglets, le bouton sur leur centre vertical
  place() {
    if (!this.hasSheetTarget) return

    const tabs = document.querySelector(".ps-tabs")
    const margin = 12
    const minWidth = Math.min(460, window.innerWidth - 2 * margin)
    let left = tabs ? tabs.getBoundingClientRect().left : window.innerWidth - minWidth - margin
    left = Math.max(margin, Math.min(left, window.innerWidth - minWidth - margin))
    const middle = tabs ? tabs.getBoundingClientRect().top + tabs.offsetHeight / 2 : 36

    this.element.style.setProperty("--ps-side-left", `${left}px`)
    this.element.style.setProperty("--ps-side-middle", `${middle}px`)
  }

  scrolled() {
    this.element.classList.toggle("ps-side--scrolled", this.sheetTarget.scrollTop > 24)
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
