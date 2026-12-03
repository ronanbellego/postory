import { Controller } from "@hotwired/stimulus"

// Barre de filtres de la Bibliothèque : changer de type ou d'étiquette applique le filtre tout de suite.
// La recherche par nom part avec la touche Entrée ou le bouton Rechercher.
export default class extends Controller {
  submit() {
    this.element.requestSubmit()
  }
}
