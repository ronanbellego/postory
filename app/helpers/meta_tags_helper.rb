# Balises meta de chaque page (#216) : titre, description et image, repris par les aperçus de lien (Open Graph,
# Twitter). Une page fixe les siens par content_for (:title, :meta_description, :meta_image) ; à défaut, ceux de
# config/meta.yml. Le nom affiché vient toujours d'app_name.
module MetaTagsHelper
  def meta_title
    content_for(:title).presence || meta_default(:title)
  end

  # Titre d'une page (#217), du plus précis au plus général, suivi du nom de l'application :
  #   page_title "Timeline", @project.title   # => « Timeline · Achat appartement · Emailia.me »
  def page_title(*parts)
    provide :title, [*parts, app_name].compact_blank.join(" · ")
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
