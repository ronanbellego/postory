import { Controller } from "@hotwired/stimulus"

// Annuaire : choix de la vue (contacts ou toile des échanges), recherche et filtre par organisation.
// La recherche et l'organisation choisie s'appliquent aux deux vues : les lignes du tableau, et dans la
// toile les contacts et leurs traits. Les membres du projet restent toujours dans la toile.
// Tant qu'aucune organisation n'est choisie, tout s'affiche ; un clic en choisit une, un second la retire, et les
// organisations choisies s'additionnent. « Autres interlocuteurs » porte une organisation vide.
export default class extends Controller {
  static targets = ["viewToggle", "panel", "search", "filter", "row", "node", "line", "status", "clear", "noMatch", "web"]

  // L'état vit dans initialize, appelé une seule fois : lors d'une mise à jour sur place, Stimulus
  // reconnecte le même contrôleur (connect est rappelé) et les choix doivent survivre
  initialize() {
    this.view = "contacts"
    this.selected = new Set()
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
    if (this.selected.has(organization)) {
      this.selected.delete(organization)
    } else {
      this.selected.add(organization)
    }
    this.refresh()
  }

  // Efface les organisations choisies et la recherche
  reset() {
    this.selected.clear()
    this.typed = ""
    this.query = ""
    if (this.hasSearchTarget) this.searchTarget.value = ""
    this.refresh()
  }

  // Après une mise à jour sur place (un contact modifié), la page revient telle que le serveur
  // l'envoie : on réapplique la vue, la recherche et l'organisation choisies
  restore() {
    if (this.hasSearchTarget) this.searchTarget.value = this.typed
    this.refresh()
  }

  // Toile (#203) : la personne survolée, ses traits et ceux avec qui elle échange ressortent, le reste s'estompe
  highlight({ currentTarget }) {
    if (!this.hasWebTarget) return

    const key = currentTarget.dataset.key
    const partners = new Set([key])
    this.lineTargets.forEach((line) => {
      const linked = line.dataset.from === key || line.dataset.to === key
      line.classList.toggle("is-linked", linked)
      if (linked) [line.dataset.from, line.dataset.to].forEach((other) => partners.add(other))
    })
    this.nodeTargets.forEach((node) => node.classList.toggle("is-linked", partners.has(node.dataset.key)))
    this.webTarget.classList.add("dir-web--focus")
  }

  unhighlight() {
    if (!this.hasWebTarget) return

    this.webTarget.classList.remove("dir-web--focus")
    this.webTarget.querySelectorAll(".is-linked").forEach((element) => element.classList.remove("is-linked"))
  }

  // private

  refresh() {
    if (!this.hasStatusTarget) return

    this.viewToggleTargets.forEach((button) => button.setAttribute("aria-pressed", button.dataset.view === this.view))
    this.panelTargets.forEach((panel) => { panel.hidden = panel.dataset.view !== this.view })
    this.filterTargets.forEach((button) =>
      button.setAttribute("aria-pressed", this.selected.has(button.dataset.organization)))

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

    const labels = this.filterTargets.filter((button) => this.selected.has(button.dataset.organization))
      .map((button) => button.dataset.label)
    this.statusTarget.textContent = labels.length > 0 ? `${this.count(visible)} · ${labels.join(", ")}` : this.count(visible)
    if (this.hasClearTarget) this.clearTarget.hidden = this.selected.size === 0 && this.query === ""
  }

  matches(element) {
    if (this.selected.size > 0 && !this.selected.has(element.dataset.organization || "")) return false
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
