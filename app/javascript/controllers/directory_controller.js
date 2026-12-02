import { Controller } from "@hotwired/stimulus"

// Annuaire : une carte d'organisation filtre la liste des contacts sur cette organisation.
// Un nouveau clic sur la même carte, ou « Tout afficher », retire le filtre.
// La carte des contacts sans organisation porte une organisation vide.
export default class extends Controller {
  static targets = ["filter", "row", "status", "reset"]

  // L'état vit dans initialize, appelé une seule fois : lors d'une mise à jour sur place, Stimulus
  // reconnecte le même contrôleur (connect est rappelé) et la sélection doit survivre
  initialize() {
    this.selected = null
  }

  connect() {
    this.refresh()
  }

  filter(event) {
    const organization = event.currentTarget.dataset.organization
    this.selected = this.selected === organization ? null : organization
    this.refresh()
  }

  reset() {
    this.selected = null
    this.refresh()
  }

  // Après une mise à jour sur place (un contact modifié), la page revient telle que le serveur
  // l'envoie : on réapplique l'organisation choisie
  restore() {
    this.refresh()
  }

  // private

  refresh() {
    this.filterTargets.forEach((button) =>
      button.setAttribute("aria-pressed", button.dataset.organization === this.selected))
    let visible = 0
    this.rowTargets.forEach((row) => {
      row.hidden = this.selected !== null && row.dataset.organization !== this.selected
      if (!row.hidden) visible += 1
    })

    const active = this.filterTargets.find((button) => button.dataset.organization === this.selected)
    this.resetTarget.hidden = this.selected === null
    this.statusTarget.textContent = this.selected === null
      ? this.count(visible)
      : `${this.count(visible)} · ${active?.dataset.label ?? ""}`
  }

  count(number) {
    return number > 1 ? `${number} contacts` : `${number} contact`
  }
}
