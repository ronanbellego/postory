# Bibliothèque : libellés des raccourcis et liens qui ajoutent ou retirent un filtre.
module LibraryHelper
  # « PDF », « Lien »… pour un type de fichier ; « Contrat et acte » pour une étiquette
  def library_label(column, value)
    if column == "file_type"
      t(value, scope: "documents.file_types", default: value.upcase_first)
    else
      value.upcase_first
    end
  end

  # Lien d'un raccourci : ajoute sa valeur aux filtres, ou la retire si elle y est déjà (second clic)
  def library_toggle_path(library, column, value)
    selected = library.selected(column)
    values = selected.include?(value) ? selected - [value] : selected + [value]
    library_filter_path(library, Library::FILTERS.fetch(column) => values)
  end

  # URL de la Bibliothèque avec les filtres en cours, en remplaçant ceux passés en argument
  def library_filter_path(library, **changes)
    filters = { q: library.query, group: library.group, file_types: library.file_types, tags: library.tags }
    project_documents_path(library.project, filters.merge(changes).compact_blank)
  end
end
