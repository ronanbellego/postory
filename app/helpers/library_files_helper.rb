# Bibliothèque : boutons pour ouvrir une version dans un nouvel onglet ou la télécharger (#27).
# Les icônes viennent de LibraryHelper#library_icon.
module LibraryFilesHelper
  # Boutons pour ouvrir une version dans un nouvel onglet ou la télécharger. Un lien Web s'ouvre directement,
  # s'il est en http(s) ; une version sans fichier ni lien n'a qu'un tiret. label nomme la version pour les
  # lecteurs d'écran : « Compromis de vente.pdf, v2 ».
  def library_file_links(project, document, label: document.name)
    label = label.presence || "la pièce"
    links = if document.file.attached?
              library_file_buttons(project, document, label)
            elsif library_web_url?(document.url)
              [library_file_link(:external, "Ouvrir le lien", "Ouvrir le lien « #{label} » dans un nouvel onglet",
                                 document.url, target: "_blank", rel: "noopener noreferrer")]
            end
    links ? tag.span(safe_join(links), class: "lib-file-links") : "—"
  end

  # Seules les adresses http(s) deviennent des liens : jamais javascript: ni data:
  def library_web_url?(url)
    url.to_s.match?(%r{\Ahttps?://\S+\z}i)
  end

  private

  # « Ouvrir » dans un nouvel onglet et « Télécharger » pour une version qui a son fichier
  def library_file_buttons(project, document, label)
    [library_file_link(:eye, "Ouvrir", "Ouvrir « #{label} » dans un nouvel onglet",
                       project_document_file_path(project, document), target: "_blank", rel: "noopener"),
     library_file_link(:download, "Télécharger", "Télécharger « #{label} »",
                       project_document_file_path(project, document, download: 1))]
  end

  # Bouton d'ouverture ou de téléchargement : une icône et un texte court, nommé en entier par aria-label.
  # data-turbo: false, car un fichier n'est pas une page que Turbo saurait afficher.
  def library_file_link(icon, text, label, url, **options)
    link_to url, class: "lib-file-link", title: label, aria: { label: label }, data: { turbo: false }, **options do
      library_icon(icon, size: 15) + tag.span(text, class: "lib-file-link-text")
    end
  end
end
