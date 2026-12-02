import { Controller } from "@hotwired/stimulus"

// Carrousel horizontal : la piste défile (au doigt, à la molette, au clavier en passant d'une carte à
// l'autre) et deux boutons avancent ou reculent d'une page. Les boutons ne s'affichent que si tout ne
// tient pas sur la largeur, et chacun se désactive en bout de piste.
export default class extends Controller {
  static targets = ["track", "nav", "previous", "next"]

  connect() {
    this.observer = new ResizeObserver(() => this.update())
    this.observer.observe(this.trackTarget)
    this.update()
  }

  disconnect() {
    this.observer?.disconnect()
  }

  previous() {
    this.scrollByPage(-1)
  }

  next() {
    this.scrollByPage(1)
  }

  update() {
    const track = this.trackTarget
    const overflow = track.scrollWidth - track.clientWidth > 1
    this.navTarget.hidden = !overflow
    this.previousTarget.disabled = track.scrollLeft <= 1
    this.nextTarget.disabled = track.scrollLeft >= track.scrollWidth - track.clientWidth - 1
  }

  // private

  scrollByPage(direction) {
    const reduce = window.matchMedia("(prefers-reduced-motion: reduce)").matches
    this.trackTarget.scrollBy({ left: direction * this.trackTarget.clientWidth * 0.8, behavior: reduce ? "auto" : "smooth" })
  }
}
