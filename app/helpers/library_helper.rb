# Bibliothèque : libellés, icônes des étiquettes de filtre, liens qui posent ou retirent un filtre, teintes des cartes.
module LibraryHelper
  VIEWS = { "table" => "Tableau", "cards" => "Cartes" }.freeze
  # Pastels des cartes (maquette V5), une teinte par étiquette de pièce dans l'ordre des plus fréquentes
  CARD_TONES = %w[blue peach green yellow periwinkle].freeze

  # Icônes au trait de la maquette V4 (viewBox 24 × 24). Le contenu est fixe, écrit ici :
  # aucune donnée de l'utilisateur n'y entre.
  LIBRARY_ICONS = {
    file: '<path d="M6 3h8l4 4v14H6z"/><path d="M14 3v4h4"/>',
    image: '<rect x="3" y="4" width="18" height="16" rx="3"/>' \
           '<circle cx="9" cy="9.5" r="1.8"/><path d="M21 16l-5-5-8 9"/>',
    sheet: '<rect x="4" y="4" width="7" height="7" rx="2"/><rect x="13" y="4" width="7" height="7" rx="2"/>' \
           '<rect x="4" y="13" width="7" height="7" rx="2"/><rect x="13" y="13" width="7" height="7" rx="2"/>',
    link: '<path d="M10 14a4 4 0 0 0 5.7 0l3-3a4 4 0 0 0-5.7-5.7l-1 1"/>' \
          '<path d="M14 10a4 4 0 0 0-5.7 0l-3 3a4 4 0 0 0 5.7 5.7l1-1"/>',
    calendar: '<rect x="3.5" y="5" width="17" height="15.5" rx="3"/><path d="M8 3v4M16 3v4M3.5 10h17"/>',
    note: '<path d="M5 4h14v11l-5 5H5z"/><path d="M14 20v-5h5"/><path d="M8.5 9h7M8.5 12.5h4"/>',
    contract: '<path d="M6 3h8l4 4v14H6z"/><path d="M14 3v4h4"/><path d="M9 13h6M9 16.5h4"/>',
    loan: '<circle cx="12" cy="12" r="9"/><path d="M15.5 8.5a4 4 0 1 0 0 7"/><path d="M7 11h6M7 13.5h6"/>',
    gauge: '<path d="M4 18a8 8 0 1 1 16 0"/><path d="M12 18l4-5"/>',
    id_card: '<rect x="3" y="5" width="18" height="14" rx="3"/><circle cx="9" cy="11" r="2.3"/>' \
             '<path d="M5.8 16c.6-1.5 1.8-2.3 3.2-2.3s2.6.8 3.2 2.3M14.5 10h4M14.5 13.5h3"/>',
    people: '<circle cx="9" cy="8" r="3.5"/><path d="M2.5 20c.8-3.6 3.4-5.5 6.5-5.5s5.7 1.9 6.5 5.5"/>' \
            '<path d="M16 4.6a3.5 3.5 0 0 1 0 6.8M18 14.8c1.8.7 3 2.4 3.5 5.2"/>',
    search: '<circle cx="11" cy="11" r="6.5"/><path d="M20 20l-4.2-4.2"/>',
    eye: '<path d="M2.5 12s3.5-6.5 9.5-6.5 9.5 6.5 9.5 6.5-3.5 6.5-9.5 6.5S2.5 12 2.5 12z"/>' \
         '<circle cx="12" cy="12" r="2.8"/>',
    download: '<path d="M12 4v11M7.5 10.5 12 15l4.5-4.5"/><path d="M5 19.5h14"/>',
    external: '<path d="M14 4h6v6M20 4l-9 9"/><path d="M18 14v5a1 1 0 0 1-1 1H5a1 1 0 0 1-1-1V7a1 1 0 0 1 1-1h5"/>',
    chevron: '<path d="M9 6l6 6-6 6"/>'
  }.freeze

  # Icône de chaque type de fichier et de chaque étiquette de la maquette ; les autres prennent :file
  VALUE_ICONS = {
    "file_type" => { "pdf" => :file, "image" => :image, "tableur" => :sheet, "lien" => :link,
                     "invitation" => :calendar, "note" => :note },
    "tag" => { "contrat et acte" => :contract, "offre de prêt" => :loan, "diagnostic" => :gauge,
               "justificatif" => :id_card, "plans et photos" => :image, "copropriété" => :people }
  }.freeze

  def library_icon(name, size: 14)
    tag.svg(LIBRARY_ICONS.fetch(name).html_safe,
            width: size, height: size, viewBox: "0 0 24 24", fill: "none", stroke: "currentColor",
            'stroke-width': 1.8, 'stroke-linecap': "round", 'stroke-linejoin': "round", 'aria-hidden': true)
  end

  def library_value_icon(column, value)
    library_icon(VALUE_ICONS.fetch(column, {}).fetch(value, :file))
  end

  # « PDF », « Lien »… pour un type de fichier ; « Contrat et acte » pour une étiquette
  def library_label(column, value)
    if column == "file_type"
      t(value, scope: "documents.file_types", default: value.upcase_first)
    else
      value.upcase_first
    end
  end

  # Lien d'une étiquette de filtre : l'ajoute aux filtres de son groupe, ou l'en retire s'il est posé
  def library_toggle_path(library, column, value)
    selected = library.selected(column)
    library_filter_path(library, column.to_sym => (selected.include?(value) ? selected - [value] : selected + [value]))
  end

  # URL de la Bibliothèque avec les filtres en cours, en remplaçant ceux passés en argument
  def library_filter_path(library, **changes)
    filters = { q: library.query, view: library.view, file_type: library.file_type, tag: library.tag }
    project_documents_path(library.project, filters.merge(changes).compact_blank)
  end

  # Teinte de la carte de chaque étiquette de pièce ; une pièce sans étiquette prend le fond neutre
  def library_card_tones(library)
    library.values("tag").each_with_index.to_h { |value, index| [value, CARD_TONES[index % CARD_TONES.size]] }
  end

  # « v1 », « v2 »… : le rang d'une version, la pièce d'origine étant la v1
  def library_version_label(rank)
    "v#{rank}"
  end

  # Expéditeur du mail d'où vient une version, ou un tiret
  def library_sender(email)
    return "—" unless email

    email.from_name.presence || email.from_address
  end

  # Objet du mail source, qui ouvre le mail dans une fenêtre sans quitter la Bibliothèque
  def library_mail_link(project, email)
    return "—" unless email

    link_to email.subject.presence || "(Sans objet)", project_email_path(project, email),
            class: "lib-mail", data: { turbo_frame: "modal" }
  end

  # Date de réception d'une version, ou un tiret
  def library_date(document)
    return "—" unless document.received_at

    tag.time(l(document.received_at.to_date, format: :timeline_with_year),
             datetime: document.received_at.to_date.iso8601)
  end

  # Taille du fichier de la version en vigueur, ou un tiret pour un lien, une note ou une pièce sans fichier
  def library_size(document)
    document.file.attached? ? number_to_human_size(document.file.byte_size) : "—"
  end
end
