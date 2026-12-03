import { Controller } from "@hotwired/stimulus"

// Une ligne de l'Annuaire modifiée sur place : « Modifier » remplace le texte par des champs, « Annuler »
// ou Échap remet les valeurs d'origine. À l'enregistrement, la page se met à jour sur place et la ligne
// revient en lecture (la classe d'édition n'existe que côté navigateur).
export default class extends Controller {
  static targets = ["first"]

  edit() {
    this.element.classList.add("dir-row--editing")
    if (this.hasFirstTarget) {
      this.firstTarget.focus()
      this.firstTarget.select()
    }
  }

  cancel() {
    if (!this.element.classList.contains("dir-row--editing")) return

    this.element.querySelectorAll("input.dir-edit").forEach((input) => { input.value = input.defaultValue })
    this.element.classList.remove("dir-row--editing")
    this.element.querySelector("button.dir-view")?.focus()
  }
}
