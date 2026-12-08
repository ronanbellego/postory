import { Controller } from "@hotwired/stimulus"

// Timeline d'un projet : recherche, filtres par famille, statut de tâche et phase, tri,
// vue condensée ou calendrier, compteur et ouverture sur « Aujourd'hui ».
//
// Tout est déjà dans la page : une rangée de grille par jour, et les barres de phase qui
// couvrent les rangées de leurs jours. Le contrôleur ne fait que montrer, cacher et inverser.
// La vue condensée cache les jours sans élément visible (règle CSS sur data-visible).
// Rien n'est enregistré : un rechargement revient à l'affichage complet, en vue condensée.
export default class extends Controller {
  static targets = ["board", "list", "day", "today", "item", "bar", "familyToggle", "statusToggle", "phaseToggle",
                    "viewToggle", "sortToggle", "search", "status", "undated", "noMatch"]

  connect() {
    this.hiddenFamilies = new Set()
    this.hiddenStatuses = new Set()
    this.hiddenPhases = new Set()
    this.query = ""
    this.typed = ""
    this.newestFirst = false
    this.view = "condensed"
    this.refresh()
    if (!this.scrollToTarget()) this.scrollToToday()
  }

  toggleFamily(event) {
    this.toggle(this.hiddenFamilies, event.currentTarget.dataset.family, event.currentTarget)
  }

  toggleStatus(event) {
    this.toggle(this.hiddenStatuses, event.currentTarget.dataset.status, event.currentTarget)
  }

  // Recherche sans tenir compte des majuscules ni des accents : « pret » trouve « Prêt »
  search(event) {
    this.typed = event.currentTarget.value
    this.query = this.normalize(this.typed.trim())
    this.refresh()
  }

  togglePhase(event) {
    this.toggle(this.hiddenPhases, event.currentTarget.dataset.phase, event.currentTarget)
  }

  setView(event) {
    const view = event.currentTarget.dataset.view
    if (!this.hasBoardTarget || this.boardTarget.dataset.view === view) return

    this.view = view
    this.applyView()
    this.scrollToToday()
  }

  // Après une mise à jour sur place (une tâche cochée, reportée, supprimée), la page revient
  // telle que le serveur l'envoie : on réapplique les filtres, la vue et l'ordre choisis.
  restore() {
    this.familyToggleTargets.forEach((button) =>
      button.setAttribute("aria-pressed", !this.hiddenFamilies.has(button.dataset.family)))
    this.statusToggleTargets.forEach((button) =>
      button.setAttribute("aria-pressed", !this.hiddenStatuses.has(button.dataset.status)))
    this.phaseToggleTargets.forEach((button) =>
      button.setAttribute("aria-pressed", !this.hiddenPhases.has(button.dataset.phase)))
    if (this.hasSearchTarget) this.searchTarget.value = this.typed
    this.itemTargets.forEach((item) => { delete item.searchText })
    this.applyView()
    if (this.newestFirst) {
      this.newestFirst = false
      this.reverse()
    }
    this.refresh()
  }

  // Inverse l'ordre des jours (et des éléments d'un même jour) ; les barres de phase suivent.
  reverse() {
    this.newestFirst = !this.newestFirst
    this.sortToggleTarget.setAttribute("aria-pressed", this.newestFirst)
    this.sortToggleTarget.querySelector("[data-label]").textContent =
      this.newestFirst ? "Plus récent en haut" : "Plus ancien en haut"
    if (!this.hasBoardTarget) return

    this.boardTarget.dataset.order = this.newestFirst ? "desc" : "asc"
    const total = this.dayTargets.length
    const place = (row) => (this.newestFirst ? total - row + 1 : row)

    this.dayTargets.forEach((day) => {
      day.style.gridRow = place(Number(day.dataset.row))
      const items = day.querySelector(".tl-day-items")
      if (items) items.append(...Array.from(items.children).reverse())
    })
    this.barTargets.forEach((bar) => {
      const [start, end] = [place(Number(bar.dataset.rowStart)), place(Number(bar.dataset.rowEnd))].sort((a, b) => a - b)
      bar.style.gridRow = `${start} / ${end + 1}`
    })
    // L'ordre du document suit l'ordre affiché, pour la lecture au clavier et à l'écran
    this.listTarget.append(...Array.from(this.listTarget.children).reverse())
  }

  // Remet tous les filtres et vide la recherche
  reset() {
    this.hiddenFamilies.clear()
    this.hiddenStatuses.clear()
    this.hiddenPhases.clear()
    this.query = ""
    this.typed = ""
    if (this.hasSearchTarget) this.searchTarget.value = ""
    this.familyToggleTargets.concat(this.statusToggleTargets, this.phaseToggleTargets)
      .forEach((button) => button.setAttribute("aria-pressed", "true"))
    this.refresh()
  }

  // Bandeau « À surveiller » : la tâche choisie vient au centre de la frise et se met en évidence,
  // quitte à effacer les filtres qui la cachaient
  reveal(event) {
    event.preventDefault()
    const url = new URL(event.currentTarget.href)
    history.replaceState(history.state, "", url.hash)
    const id = decodeURIComponent(url.hash.slice(1))
    if (this.itemTargets.find((element) => element.id === id)?.hidden) this.reset()
    this.scrollToTarget()
  }

  // private

  applyView() {
    if (this.hasBoardTarget) this.boardTarget.dataset.view = this.view
    this.viewToggleTargets.forEach((button) => button.setAttribute("aria-pressed", button.dataset.view === this.view))
  }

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
    const visiblePhases = new Set()
    let visible = 0
    this.itemTargets.forEach((item) => {
      const hidden = this.hiddenFamilies.has(item.dataset.family) ||
        (item.dataset.status !== "" && this.hiddenStatuses.has(item.dataset.status)) ||
        this.hiddenPhases.has(item.dataset.phase) ||
        !this.matches(item)
      item.hidden = hidden
      if (!hidden) {
        visible += 1
        visiblePhases.add(item.dataset.phase)
      }
    })

    this.dayTargets.forEach((day) => {
      day.dataset.visible = day.querySelector("[data-timeline-target='item']:not([hidden])") !== null
    })
    this.barTargets.forEach((bar) => { bar.hidden = !visiblePhases.has(bar.dataset.phase) })

    if (this.hasUndatedTarget) {
      this.undatedTarget.hidden = !this.undatedTarget.querySelector("[data-timeline-target='item']:not([hidden])")
    }
    if (this.hasNoMatchTarget) this.noMatchTarget.hidden = visible > 0

    const total = this.itemTargets.length
    this.statusTarget.textContent = visible === total
      ? this.shown(total)
      : `${this.shown(visible)} sur ${total}`
  }

  matches(item) {
    if (this.query === "") return true
    item.searchText ??= this.normalize(item.dataset.search || "")
    return item.searchText.includes(this.query)
  }

  normalize(text) {
    return text.normalize("NFD").replace(/\p{Diacritic}/gu, "").toLowerCase()
  }

  // « 1 élément affiché », « 0 élément affiché », « 16 éléments affichés »
  shown(count) {
    return count > 1 ? `${count} éléments affichés` : `${count} élément affiché`
  }

  // Un lien vers un élément précis (depuis l'Annuaire : « Apparu dans … ») l'amène au centre de l'écran
  // et le met en évidence. Une classe plutôt que :target, que Turbo ne déclenche pas en changeant d'adresse.
  scrollToTarget() {
    const id = decodeURIComponent(window.location.hash.slice(1))
    const item = id && this.itemTargets.find((element) => element.id === id)
    if (!item || item.hidden) return false

    this.itemTargets.forEach((element) => element.classList.toggle("tl-item--targeted", element === item))
    item.scrollIntoView({ block: "center", behavior: "instant" })
    return true
  }

  // Place le repère « Aujourd'hui » au tiers de l'écran, s'il n'est pas déjà en haut de la frise
  scrollToToday() {
    if (!this.hasTodayTarget) return

    const top = this.todayTarget.getBoundingClientRect().top + window.scrollY - window.innerHeight / 3
    window.scrollTo({ top: Math.max(top, 0), behavior: "instant" })
  }
}
