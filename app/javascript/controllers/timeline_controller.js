import { Controller } from "@hotwired/stimulus"

// Timeline d'un projet : recherche, filtres par famille, statut de tâche et phase,
// vue condensée ou calendrier, compteur et ouverture sur « Aujourd'hui ».
//
// Tout est déjà dans la page, le plus récent en haut : une rangée de grille par jour, et les barres
// de phase qui couvrent les rangées de leurs jours. Le contrôleur ne fait que montrer et cacher.
// La vue condensée cache les jours sans élément visible (règle CSS sur data-visible).
// Filtres par sélection : tant qu'aucune étiquette d'une ligne n'est choisie, la ligne ne filtre pas ;
// les étiquettes choisies d'une ligne s'additionnent (phase A OU phase B), les lignes se combinent
// (famille ET statut ET phase). Choisir un statut ne garde que les tâches.
// Rien n'est enregistré : un rechargement revient à l'affichage complet, en vue condensée.
export default class extends Controller {
  static targets = ["board", "day", "today", "item", "bar", "familyToggle", "statusToggle", "phaseToggle",
                    "viewToggle", "search", "status", "clear", "undated", "noMatch",
                    "timelinePane", "tablePane", "suggestionsToggle"]
  static values = { project: String }

  connect() {
    this.families = new Set()
    this.statuses = new Set()
    this.phases = new Set()
    this.query = ""
    this.typed = ""
    this.view = "condensed"
    this.applySuggestions()
    this.refresh()
    // La Timeline s'ouvre en haut de la page ; seul un lien vers un élément précis la fait défiler jusqu'à lui
    this.scrollToTarget()
  }

  toggleFamily(event) {
    this.toggle(this.families, event.currentTarget.dataset.family, event.currentTarget)
  }

  toggleStatus(event) {
    this.toggle(this.statuses, event.currentTarget.dataset.status, event.currentTarget)
  }

  // Recherche sans tenir compte des majuscules ni des accents : « pret » trouve « Prêt »
  search(event) {
    this.typed = event.currentTarget.value
    this.query = this.normalize(this.typed.trim())
    this.refresh()
  }

  togglePhase(event) {
    this.toggle(this.phases, event.currentTarget.dataset.phase, event.currentTarget)
  }

  // « Masquer » les suggestions de l'agent sous les mails (#41) : le choix est gardé dans le navigateur, par projet
  toggleSuggestions() {
    this.suggestionsHidden = !this.suggestionsHidden
    try {
      if (this.suggestionsHidden) {
        localStorage.setItem(this.suggestionsKey, "hidden")
      } else {
        localStorage.removeItem(this.suggestionsKey)
      }
    } catch { /* stockage indisponible : le choix vaut pour la page */ }
    this.applySuggestions()
  }

  setView(event) {
    const view = event.currentTarget.dataset.view
    if (this.view === view) return

    this.view = view
    this.applyView()
    if (view !== "table") this.scrollToToday()
  }

  // Après une mise à jour sur place (une tâche cochée, reportée, supprimée), la page revient
  // telle que le serveur l'envoie : on réapplique les filtres et la vue choisis.
  restore() {
    this.pressSelected()
    if (this.hasSearchTarget) this.searchTarget.value = this.typed
    this.itemTargets.forEach((item) => { delete item.searchText })
    this.applyView()
    this.applySuggestions()
    this.refresh()
  }

  // Efface les filtres et la recherche
  reset() {
    this.families.clear()
    this.statuses.clear()
    this.phases.clear()
    this.query = ""
    this.typed = ""
    if (this.hasSearchTarget) this.searchTarget.value = ""
    this.pressSelected()
    this.refresh()
  }

  // private

  get suggestionsKey() {
    return `postory:timeline:${this.projectValue}:suggestions`
  }

  applySuggestions() {
    if (this.suggestionsHidden === undefined) {
      try {
        this.suggestionsHidden = localStorage.getItem(this.suggestionsKey) === "hidden"
      } catch {
        this.suggestionsHidden = false
      }
    }
    this.element.classList.toggle("tl--suggestions-hidden", this.suggestionsHidden)
    this.suggestionsToggleTargets.forEach((button) => {
      button.textContent = this.suggestionsHidden ? "Afficher" : "Masquer"
    })
  }

  // « Tableau » (#206) remplace la frise, ses filtres et le non daté par les données brutes
  applyView() {
    const table = this.view === "table"
    if (this.hasTimelinePaneTarget) this.timelinePaneTarget.hidden = table
    if (this.hasTablePaneTarget) this.tablePaneTarget.hidden = !table
    if (this.hasBoardTarget && !table) this.boardTarget.dataset.view = this.view
    this.viewToggleTargets.forEach((button) => button.setAttribute("aria-pressed", button.dataset.view === this.view))
  }

  toggle(selected, value, button) {
    if (selected.has(value)) {
      selected.delete(value)
    } else {
      selected.add(value)
    }
    button.setAttribute("aria-pressed", selected.has(value))
    this.refresh()
  }

  pressSelected() {
    this.familyToggleTargets.forEach((button) =>
      button.setAttribute("aria-pressed", this.families.has(button.dataset.family)))
    this.statusToggleTargets.forEach((button) =>
      button.setAttribute("aria-pressed", this.statuses.has(button.dataset.status)))
    this.phaseToggleTargets.forEach((button) =>
      button.setAttribute("aria-pressed", this.phases.has(button.dataset.phase)))
  }

  // Une ligne sans étiquette choisie ne filtre pas
  passes(selected, value) {
    return selected.size === 0 || selected.has(value)
  }

  refresh() {
    const visiblePhases = new Set()
    let visible = 0
    this.itemTargets.forEach((item) => {
      const hidden = !this.passes(this.families, item.dataset.family) ||
        !this.passes(this.statuses, item.dataset.status) ||
        !this.passes(this.phases, item.dataset.phase) ||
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
    if (this.hasClearTarget) {
      this.clearTarget.hidden = this.families.size + this.statuses.size + this.phases.size === 0 && this.query === ""
    }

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
