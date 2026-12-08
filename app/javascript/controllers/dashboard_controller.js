import { Controller } from "@hotwired/stimulus"

// Tableau de bord (#175) : chaque mail à traiter se plie et se déplie, « Tout déplier » et « Tout replier »
// agissent sur tous. Les mails repliés sont retenus pour la session de l'onglet : après « Ajouter à la Timeline »
// ou « Refuser », la page revient du serveur tout dépliée, et on replie de nouveau ce que l'utilisateur avait replié.
export default class extends Controller {
  static targets = ["mail"]
  static values = { project: Number }

  connect() {
    this.restore()
  }

  expandAll() {
    this.setAll(true)
  }

  collapseAll() {
    this.setAll(false)
  }

  // Un mail plié ou déplié à la main
  remember(event) {
    const closed = this.closed
    if (event.currentTarget.open) closed.delete(event.currentTarget.id)
    else closed.add(event.currentTarget.id)
    this.save(closed)
  }

  restore() {
    const closed = this.closed
    this.mailTargets.forEach((mail) => { mail.open = !closed.has(mail.id) })
  }

  // private

  setAll(open) {
    this.mailTargets.forEach((mail) => { mail.open = open })
    this.save(new Set(open ? [] : this.mailTargets.map((mail) => mail.id)))
  }

  get storageKey() {
    return `dashboard:${this.projectValue}:closed`
  }

  get closed() {
    try {
      return new Set(JSON.parse(sessionStorage.getItem(this.storageKey)) || [])
    } catch {
      return new Set()
    }
  }

  save(closed) {
    try {
      sessionStorage.setItem(this.storageKey, JSON.stringify([...closed]))
    } catch {
      // Stockage indisponible (navigation privée) : le pliage vaut jusqu'au prochain rechargement
    }
  }
}
