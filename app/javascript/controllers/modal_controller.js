import { Controller } from "@hotwired/stimulus"
import { Turbo } from "@hotwired/turbo-rails"

// Fenêtre (<dialog>) chargée dans le Turbo Frame « modal » : elle s'ouvre à son arrivée.
// À sa fermeture (bouton, Annuler, touche Échap), le cadre est vidé pour qu'un nouveau clic
// recharge le formulaire. Ouverte directement par son adresse, elle ramène à la Timeline.
//
// Panneau latéral (projects/layout/_side_panel) : le panneau part du bord gauche des onglets, qu'il
// masque, jusqu'au bord droit de l'écran ; le bouton rond qui le ferme se place à sa gauche, centré sur
// la barre du haut. Un clic hors du panneau le ferme ; le titre se réduit quand le contenu défile.
// Un lien du panneau qui ouvre un autre élément dans le panneau garde l'adresse de l'élément quitté
// (sur le Turbo Frame, le temps que le panneau reste ouvert) : le bouton « Retour » y ramène.
export default class extends Controller {
  static values = { returnUrl: String }
  static targets = ["sheet", "closer", "back"]

  connect() {
    this.place()
    if (this.hasBackTarget) this.backTarget.hidden = this.history.length === 0
    if (!this.element.open) this.element.showModal()
  }

  // Avant qu'un lien du panneau n'y charge un autre élément, retient l'élément affiché
  remember(event) {
    const link = event.target.closest("a[href]")
    if (!link || !this.frame || !this.opensInPanel(link)) return

    this.history = [...this.history, this.frame.src || window.location.href]
  }

  back() {
    const history = this.history
    const previous = history.pop()
    if (!previous) return

    this.history = history
    this.frame.src = previous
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
    // Les onglets glissent encore en arrivant dans le projet (#189) : on se place sur leur position finale
    const arriving = tabs?.getAnimations().filter((animation) => animation.playState === "running") || []
    if (arriving.length) Promise.all(arriving.map((animation) => animation.finished)).then(() => this.place())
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
    const frame = this.frame
    if (frame) delete frame.dataset.panelHistory
    if (frame?.hasAttribute("src")) {
      frame.removeAttribute("src")
      frame.innerHTML = ""
    } else if (this.hasReturnUrlValue) {
      Turbo.visit(this.returnUrlValue)
    }
  }

  // private

  get frame() {
    return this.element.closest("turbo-frame")
  }

  get history() {
    return JSON.parse(this.frame?.dataset.panelHistory || "[]")
  }

  set history(urls) {
    this.frame.dataset.panelHistory = JSON.stringify(urls)
  }

  // Un lien charge le panneau s'il reste dans le cadre : ni nouvel onglet, ni sortie vers la page, ni autre site
  opensInPanel(link) {
    const url = new URL(link.href, window.location.href)
    return url.origin === window.location.origin && link.target !== "_blank" &&
      link.dataset.turboFrame !== "_top" && link.dataset.turbo !== "false" && !link.hasAttribute("download")
  }
}
