import { Controller } from "@hotwired/stimulus"

// Timeline d'un projet : filtres par famille et par phase, tri, compteur, ouverture sur « Aujourd'hui ».
// Tous les éléments sont déjà dans la page : le contrôleur ne fait que les montrer, les cacher
// et inverser leur ordre. Rien n'est enregistré : un rechargement revient à l'affichage complet.
export default class extends Controller {
  static targets = ["list", "item", "today", "familyToggle", "phaseToggle", "sortToggle", "status",
                    "undated", "noMatch"]

  connect() {
    this.hiddenFamilies = new Set()
    this.hiddenPhases = new Set()
    this.newestFirst = false
    this.refresh()
    this.scrollToToday()
  }

  toggleFamily(event) {
    this.toggle(this.hiddenFamilies, event.currentTarget.dataset.family, event.currentTarget)
  }

  togglePhase(event) {
    this.toggle(this.hiddenPhases, event.currentTarget.dataset.phase, event.currentTarget)
  }

  // Inverse l'ordre de la frise ; le repère « Aujourd'hui » suit, puisqu'il est dans la liste.
  reverse() {
    this.newestFirst = !this.newestFirst
    this.listTarget.append(...Array.from(this.listTarget.children).reverse())
    this.sortToggleTarget.setAttribute("aria-pressed", this.newestFirst)
    this.sortToggleTarget.querySelector("[data-label]").textContent =
      this.newestFirst ? "Plus récent en haut" : "Plus ancien en haut"
  }

  // Remet tous les filtres
  reset() {
    this.hiddenFamilies.clear()
    this.hiddenPhases.clear()
    this.familyToggleTargets.concat(this.phaseToggleTargets)
      .forEach((button) => button.setAttribute("aria-pressed", "true"))
    this.refresh()
  }

  // private

  toggle(hiddenSet, value, button) {
    if (hiddenSet.has(value)) {
      hiddenSet.delete(value)
    } else {
      hiddenSet.add(value)
    }
    button.setAttribute("aria-pressed", !hiddenSet.has(value))
    this.refresh()
  }

  refresh() {
    let visible = 0
    this.itemTargets.forEach((item) => {
      const hidden = this.hiddenFamilies.has(item.dataset.family) || this.hiddenPhases.has(item.dataset.phase)
      item.hidden = hidden
      if (!hidden) visible += 1
    })

    if (this.hasUndatedTarget) {
      this.undatedTarget.hidden = !this.undatedTarget.querySelector("[data-timeline-target='item']:not([hidden])")
    }
    if (this.hasNoMatchTarget) this.noMatchTarget.hidden = visible > 0

    const total = this.itemTargets.length
    this.statusTarget.textContent = visible === total
      ? `${total} éléments affichés`
      : `${visible} éléments affichés sur ${total}`
  }

  // À l'ouverture, place le repère « Aujourd'hui » au tiers de l'écran, s'il y a du passé au-dessus
  scrollToToday() {
    if (!this.hasTodayTarget || !this.todayTarget.previousElementSibling) return

    const top = this.todayTarget.getBoundingClientRect().top + window.scrollY - window.innerHeight / 3
    window.scrollTo({ top: Math.max(top, 0), behavior: "instant" })
  }
}
