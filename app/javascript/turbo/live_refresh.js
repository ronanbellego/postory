// Mails importés en arrière-plan (#258) : quand l'import Gmail ou la synchronisation rattache des mails au projet,
// le serveur envoie l'action « live_refresh » sur le flux du projet (ImportedMailsNotifier). La page se met à jour
// sur place (morph, défilement gardé), comme après une modification. Si une fenêtre ou le panneau latéral est
// ouvert, le rafraîchissement attend sa fermeture : on ne ferme rien sous les yeux de l'utilisateur.
import { Turbo } from "@hotwired/turbo-rails"

let pending = false

function refresh() {
  pending = false
  Turbo.session.refresh(window.location.href)
}

Turbo.StreamActions.live_refresh = function () {
  if (document.querySelector("dialog[open]")) {
    pending = true
  } else {
    refresh()
  }
}

// L'événement « close » d'un <dialog> ne remonte pas : on l'écoute en phase de capture
document.addEventListener("close", (event) => {
  if (pending && event.target instanceof HTMLDialogElement && !document.querySelector("dialog[open]")) refresh()
}, true)

// Une page chargée entre-temps (formulaire envoyé depuis la fenêtre, autre vue) est déjà à jour
document.addEventListener("turbo:load", () => { pending = false })
