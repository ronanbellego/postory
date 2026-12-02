import { Controller } from "@hotwired/stimulus"

// Accueil : déplie une carte de projet à la fois, et filtre les cartes (Tous, En cours, Partagés, Archivés)
export default class extends Controller {
  static targets = ["card", "filter", "empty"]

  toggle(event) {
    const button = event.currentTarget
    const open = button.getAttribute("aria-expanded") !== "true"

    this.cardTargets.forEach((card) => {
      const toggle = card.querySelector("[aria-controls]")
      const isThis = toggle === button
      toggle.setAttribute("aria-expanded", String(isThis && open))
      document.getElementById(toggle.getAttribute("aria-controls")).hidden = !(isThis && open)
    })
  }

  filter(event) {
    const key = event.currentTarget.dataset.filter
    this.filterTargets.forEach((button) => button.setAttribute("aria-pressed", String(button === event.currentTarget)))

    let visible = 0
    this.cardTargets.forEach((card) => {
      const shown = key === "all" || card.dataset.filters.split(" ").includes(key)
      card.hidden = !shown
      if (shown) visible++
    })
    this.emptyTarget.hidden = visible > 0
  }
}
