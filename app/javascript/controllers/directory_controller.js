import { Controller } from "@hotwired/stimulus"

// Annuaire : choix de la vue (contacts ou toile des échanges), recherche et filtre par organisation.
// La recherche et l'organisation choisie s'appliquent aux deux vues : les lignes du tableau, et dans la
// toile les contacts et leurs traits. Les membres du projet restent toujours dans la toile.
// Un second clic sur l'étiquette choisie retire le filtre ; « Autres interlocuteurs » porte une organisation vide.
export default class extends Controller {
  static targets = ["viewToggle", "panel", "search", "filter", "row", "node", "line", "status", "noMatch"]

  // L'état vit dans initialize, appelé une seule fois : lors d'une mise à jour sur place, Stimulus
  // reconnecte le même contrôleur (connect est rappelé) et les choix doivent survivre
  initialize() {
    this.view = "contacts"
    this.selected = null
    this.typed = ""
    this.query = ""
  }

  connect() {
    this.refresh()
  }

  setView(event) {
    this.view = event.currentTarget.dataset.view
    this.refresh()
  }

  search(event) {
    this.typed = event.target.value
    this.query = this.normalize(this.typed.trim())
    this.refresh()
  }

  filter(event) {
    const organization = event.currentTarget.dataset.organization
    this.selected = this.selected === organization ? null : organization
    this.refresh()
  }

  // Après une mise à jour sur place (un contact modifié), la page revient telle que le serveur
  // l'envoie : on réapplique la vue, la recherche et l'organisation choisies
  restore() {
    if (this.hasSearchTarget) this.searchTarget.value = this.typed
    this.refresh()
  }

  // private

  refresh() {
    if (!this.hasStatusTarget) return

    this.viewToggleTargets.forEach((button) => button.setAttribute("aria-pressed", button.dataset.view === this.view))
    this.panelTargets.forEach((panel) => { panel.hidden = panel.dataset.view !== this.view })
    this.filterTargets.forEach((button) =>
      button.setAttribute("aria-pressed", button.dataset.organization === this.selected))

    let visible = 0
    this.rowTargets.forEach((row) => {
      row.hidden = !this.matches(row)
      if (!row.hidden) visible += 1
    })
    if (this.hasNoMatchTarget) this.noMatchTarget.hidden = visible > 0

    const shown = new Set()
    this.nodeTargets.forEach((node) => {
      // Un membre du projet n'a pas d'organisation à filtrer : il reste affiché
      node.hidden = node.dataset.organization !== undefined && !this.matches(node)
      if (!node.hidden) shown.add(node.dataset.key)
    })
    // Les traits sont du SVG, sans attribut hidden : on les cache par leur style
    this.lineTargets.forEach((line) => {
      line.style.display = shown.has(line.dataset.from) && shown.has(line.dataset.to) ? "" : "none"
    })

    const active = this.filterTargets.find((button) => button.dataset.organization === this.selected)
    this.statusTarget.textContent = active ? `${this.count(visible)} · ${active.dataset.label}` : this.count(visible)
  }

  matches(element) {
    if (this.selected !== null && (element.dataset.organization || "") !== this.selected) return false
    if (this.query === "") return true
    element.searchText ??= this.normalize(element.dataset.search || "")
    return element.searchText.includes(this.query)
  }

  normalize(text) {
    return text.normalize("NFD").replace(/\p{Diacritic}/gu, "").toLowerCase()
  }

  count(number) {
    return number > 1 ? `${number} contacts` : `${number} contact`
  }
}
