# Balises meta de chaque page (#216) : titre, description et image, repris par les aperçus de lien (Open Graph,
# Twitter). Une page fixe les siens par content_for (:title, :meta_description, :meta_image) ; à défaut, ceux de
# config/meta.yml. Le nom affiché vient toujours d'app_name.
module MetaTagsHelper
  def meta_title
    content_for(:title).presence || meta_default(:title)
  end

  TITLE_PART_LENGTH = 60

  # Titre d'une page (#217), du plus précis au plus général, suivi du nom de l'application :
  #   page_title "Timeline", @project.title   # => « Timeline · Achat appartement · Emailia.me »
  # Le premier titre posé gagne : une fenêtre ouverte hors d'un Turbo Frame pose le sien, puis rend l'accueil, qui
  # ne le remplace pas (provide ajouterait le second au premier). Chaque partie est tronquée : un objet de mail ou
  # un nom de pièce peut être long, et le titre reste dans l'historique du navigateur.
  def page_title(*parts)
    return if content_for?(:title)

    parts = parts.compact_blank.map { |part| part.to_s.squish.truncate(TITLE_PART_LENGTH) }
    provide :title, [*parts, app_name].join(" · ")
  end

  def meta_description
    content_for(:meta_description).presence || meta_default(:description)
  end

  # Adresse absolue de l'image, exigée par Open Graph ; nil sans image
  def meta_image
    image = content_for(:meta_image).presence || meta_config[:image].presence
    image_url(image) if image
  end

  # Adresse de la page, sans ses paramètres
  def meta_url
    "#{request.base_url}#{request.path}"
  end

  def meta_config
    Rails.configuration.x.meta
  end

  private

  def meta_default(key)
    format(meta_config.fetch(key).to_s.squish, app_name:)
  end
end
