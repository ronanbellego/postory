import { Controller } from "@hotwired/stimulus"

// Place le panneau des mails d'un contact (popover natif) sous le bouton qui l'ouvre, sans dépasser
// de l'écran. Le popover s'affiche au-dessus de la page : le tableau, qui défile, ne le coupe pas.
export default class extends Controller {
  static targets = ["button", "panel"]

  place(event) {
    if (event.newState !== "open") return

    const button = this.buttonTarget.getBoundingClientRect()
    const panel = this.panelTarget
    panel.style.top = `${button.bottom + window.scrollY + 6}px`
    panel.style.left = `${button.left + window.scrollX}px`

    // Une fois affiché, le panneau connaît sa largeur : on le ramène dans l'écran si besoin
    requestAnimationFrame(() => {
      const overflow = panel.getBoundingClientRect().right - (document.documentElement.clientWidth - 16)
      if (overflow > 0) panel.style.left = `${Math.max(16, button.left - overflow) + window.scrollX}px`
    })
  }
}
