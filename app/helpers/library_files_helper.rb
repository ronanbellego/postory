# Bibliothèque : ouvrir une version dans le panneau latéral, avec son aperçu (#193), la télécharger, ou l'ouvrir
# dans un nouvel onglet depuis le panneau (#27). Les icônes viennent de LibraryHelper#library_icon.
module LibraryFilesHelper
  # Boutons d'une version dans le tableau : « Ouvrir » dans le panneau latéral, et « Télécharger » si elle a
  # son fichier. label nomme la version pour les lecteurs d'écran : « Compromis de vente.pdf, v2 ».
  # open: false sur la ligne d'une pièce, que son nom ouvre déjà (#237)
  def library_file_links(project, document, label: document.name, open: true)
    label = label.presence || "la pièce"
    links = open ? [library_open_link(project, document, label)] : []
    links << library_download_link(project, document, label) if document.file.attached?
    tag.span(safe_join(links), class: "lib-file-links")
  end

  # Boutons de la version affichée dans le panneau : son fichier (ou son lien Web) dans un nouvel onglet, et
  # son téléchargement. Rien pour une note ou une version sans fichier ni lien.
  def library_preview_links(project, document, label: document.name)
    label = label.presence || "la pièce"
    links = if document.file.attached?
              [library_file_link(:external, "Nouvel onglet", "Ouvrir « #{label} » dans un nouvel onglet",
                                 project_document_file_path(project, document), target: "_blank", rel: "noopener"),
               library_download_link(project, document, label)]
            elsif library_web_url?(document.url)
              [library_file_link(:external, "Ouvrir le lien", "Ouvrir le lien « #{label} » dans un nouvel onglet",
                                 document.url, target: "_blank", rel: "noopener noreferrer")]
            end
    links ? tag.span(safe_join(links), class: "lib-file-links") : nil
  end

  # Panneau de la pièce, ouvert sur la version donnée
  def library_panel_path(project, document)
    project_document_path(project, document.original_id || document.id, version: document.id)
  end

  # Aperçu d'une version dans le panneau : :pdf (dans un cadre), :image, :note, :link ou :none. Seuls les types
  # que le navigateur affiche sans risque (ActiveStorage.content_types_allowed_inline) ont un aperçu.
  def library_preview_kind(document)
    return :note if document.note? && document.extracted_text.present?
    return (library_web_url?(document.url) ? :link : :none) unless document.file.attached?

    type = document.file.blob.content_type
    return :none unless ActiveStorage.content_types_allowed_inline.include?(type)
    return :pdf if type == "application/pdf"

    type.start_with?("image/") ? :image : :none
  end

  # Seules les adresses http(s) deviennent des liens : jamais javascript: ni data:
  def library_web_url?(url)
    url.to_s.match?(%r{\Ahttps?://\S+\z}i)
  end

  private

  # « Ouvrir » : la version dans le panneau latéral (Turbo Frame « modal »)
  def library_open_link(project, document, label)
    title = "Ouvrir « #{label} »"
    link_to library_panel_path(project, document), class: "ps-action lib-file-link", title:, aria: { label: title },
                                                   data: { turbo_frame: "modal" } do
      library_icon(:eye, size: 14) + tag.span("Ouvrir", class: "lib-file-link-text")
    end
  end

  def library_download_link(project, document, label)
    library_file_link(:download, "Télécharger", "Télécharger « #{label} »",
                      project_document_file_path(project, document, download: 1))
  end

  # Bouton d'ouverture ou de téléchargement : une icône et un texte court, nommé en entier par aria-label.
  # data-turbo: false, car un fichier n'est pas une page que Turbo saurait afficher.
  def library_file_link(icon, text, label, url, **options)
    link_to url, class: "ps-action lib-file-link", title: label, aria: { label: label }, data: { turbo: false },
                 **options do
      library_icon(icon, size: 14) + tag.span(text, class: "lib-file-link-text")
    end
  end
end
