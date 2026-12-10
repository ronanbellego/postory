import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = [
    "input", "send", "panel", "messages", "status",
    "history", "historyList"
  ]

  static values = {
    conversationsUrl: String,
    askUrlTemplate: String,
    emailUrlTemplate: String,
    documentUrlTemplate: String
  }

  connect() {
    this.conversationId = null
    this.busy = false
  }

  async submit(event) {
    event.preventDefault()

    const query = this.inputTarget.value.trim()
    if (!query || this.busy) return

    this.showPanel()
    this.historyTarget.hidden = true
    this.busy = true
    this.sendTarget.disabled = true
    this.statusTarget.textContent = "Recherche en cours…"

    this.appendMessage("user", query)
    this.inputTarget.value = ""

    try {
      if (!this.conversationId) {
        await this.createConversation()
      }

      const response = await this.request(
        this.askUrlTemplateValue.replace("__ID__", this.conversationId),
        {
          method: "POST",
          headers: { "Content-Type": "application/json" },
          body: JSON.stringify({ query })
        }
      )

      this.appendMessage("assistant", response.message.content, response.message.sources || [])
      this.statusTarget.textContent = ""
    } catch (error) {
      this.statusTarget.textContent = error.message || "Une erreur est survenue."
    } finally {
      this.busy = false
      this.sendTarget.disabled = false
      this.inputTarget.focus()
    }
  }

  async createConversation() {
    const response = await this.request(this.conversationsUrlValue, {
      method: "POST"
    })

    this.conversationId = response.id
  }

  async newConversation() {
    if (this.busy) return

    try {
      const response = await this.request(this.conversationsUrlValue, {
        method: "POST"
      })

      this.conversationId = response.id
      this.messagesTarget.replaceChildren()
      this.historyTarget.hidden = true
      this.showPanel()
      this.statusTarget.textContent = "Nouvelle conversation"
    } catch (error) {
      this.statusTarget.textContent = error.message
    }
  }

  async toggleHistory() {
    this.showPanel()
    const opening = this.historyTarget.hidden
    this.historyTarget.hidden = !opening

    if (!opening) return

    try {
      const conversations = await this.request(this.conversationsUrlValue)
      this.historyListTarget.replaceChildren()

      if (conversations.length === 0) {
        this.addText(this.historyListTarget, "Aucune conversation précédente.", "ps-assistant-empty")
        return
      }

      conversations.forEach((conversation) => {
        const button = document.createElement("button")
        button.type = "button"
        button.className = "ps-assistant-history-item"
        button.textContent = conversation.title
        button.addEventListener("click", () => this.openConversation(conversation.id))
        this.historyListTarget.append(button)
      })
    } catch (error) {
      this.statusTarget.textContent = error.message
    }
  }

  async openConversation(id) {
    if (this.busy) return

    try {
      const conversation = await this.request(`${this.conversationsUrlValue}/${id}`)
      this.conversationId = conversation.id
      this.messagesTarget.replaceChildren()

      conversation.messages.forEach((message) => {
        this.appendMessage(message.role, message.content, message.sources || [])
      })

      this.historyTarget.hidden = true
      this.statusTarget.textContent = ""
      this.showPanel()
    } catch (error) {
      this.statusTarget.textContent = error.message
    }
  }

  appendMessage(role, content, sources = []) {
    const article = document.createElement("article")
    article.className = `ps-assistant-message ps-assistant-message--${role}`

    const label = document.createElement("strong")
    label.className = "ps-assistant-message-label"
    label.textContent = role === "user" ? "Vous" : "Assistant"

    const body = document.createElement("p")
    body.className = "ps-assistant-message-content"
    body.textContent = content

    article.append(label, body)

    if (role === "assistant" && sources.length > 0) {
      const sourceSection = document.createElement("div")
      sourceSection.className = "ps-assistant-sources"

      const heading = document.createElement("strong")
      heading.textContent = "Sources"
      sourceSection.append(heading)

      sources.forEach((source) => {
        const item = document.createElement("div")
        item.className = "ps-assistant-source"

        const title = source.title || `${source.type} ${source.record_id}`
        const projectId = source.project_id
        const template = source.type === "email"
          ? this.emailUrlTemplateValue
          : source.type === "document"
            ? this.documentUrlTemplateValue
            : null

        if (template && projectId && source.record_id) {
          const link = document.createElement("a")
          link.href = template
            .replace("__PROJECT_ID__", encodeURIComponent(projectId))
            .replace("__ID__", encodeURIComponent(source.record_id))
          link.textContent = title
          item.append(link)
        } else {
          const text = document.createElement("span")
          text.textContent = title
          item.append(text)
        }

        if (source.date) {
          const date = document.createElement("small")
          date.textContent = ` · ${source.date}`
          item.append(date)
        }

        if (source.excerpt) {
          const excerpt = document.createElement("p")
          excerpt.className = "ps-assistant-source-excerpt"
          excerpt.textContent = source.excerpt
          item.append(excerpt)
        }

        sourceSection.append(item)
      })

      article.append(sourceSection)
    }

    this.messagesTarget.append(article)
    this.messagesTarget.scrollTop = this.messagesTarget.scrollHeight
  }

  async request(url, options = {}) {
    const csrfToken = document.querySelector('meta[name="csrf-token"]')?.content

    const response = await fetch(url, {
      credentials: "same-origin",
      ...options,
      headers: {
        Accept: "application/json",
        ...(csrfToken ? { "X-CSRF-Token": csrfToken } : {}),
        ...options.headers
      }
    })

    const data = await response.json()

    if (!response.ok) {
      throw new Error(data.error || "La requête n'a pas abouti.")
    }

    return data
  }

  showPanel() {
    this.panelTarget.hidden = false
  }

  // Ferme la fenêtre (#212) ; la conversation en cours est gardée et revient à la question suivante
  close() {
    if (this.panelTarget.hidden) return

    this.panelTarget.hidden = true
    this.historyTarget.hidden = true
  }

  // Un clic hors de la barre de conversation ferme la fenêtre. composedPath garde la trace d'un élément retiré
  // de la page par le clic lui-même (une conversation précédente qu'on ouvre, par exemple).
  closeOnOutsideClick(event) {
    if (event.composedPath().includes(this.element)) return

    this.close()
  }

  addText(container, value, className) {
    const element = document.createElement("p")
    element.className = className
    element.textContent = value
    container.append(element)
  }
}
