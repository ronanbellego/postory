import { Controller } from "@hotwired/stimulus"

// « Modifier » sur place, comme dans l'Annuaire (contact_row_controller) : une ligne de la Bibliothèque ou le
// détail d'un élément de la Timeline remplace son texte par des champs. « Annuler » ou Échap remettent les
// valeurs d'origine (form.reset, qui couvre aussi les champs rattachés par leur attribut form). À
// l'enregistrement, la page se met à jour sur place et l'élément revient en lecture : la classe d'édition
// n'existe que côté navigateur.
export default class extends Controller {
  static targets = ["first", "view"]
  static classes = ["editing"]

  edit(event) {
    event?.preventDefault()
    event?.stopPropagation()
    this.element.classList.add(this.editingClass)
    if (this.hasFirstTarget) {
      this.firstTarget.focus()
      this.firstTarget.select?.()
    }
  }

  cancel(event) {
    event?.stopPropagation()
    if (!this.element.classList.contains(this.editingClass)) return

    event?.preventDefault()
    this.element.querySelectorAll("form").forEach((form) => form.reset())
    this.element.classList.remove(this.editingClass)
    if (this.hasViewTarget) this.viewTarget.focus()
  }
}
