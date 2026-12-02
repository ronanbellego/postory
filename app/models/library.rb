# Bibliothèque d'un projet : ses pièces, filtrées par nom, type de fichier et étiquette.
#
#   library = Library.new(project, query: "prêt", file_types: ["pdf"], tags: [], group: "tag")
#   library.documents   # pièces filtrées, les plus récentes d'abord, les non datées à la fin
#   library.shortcuts   # { "pdf" => 4, "lien" => 1 } : nombre de pièces par valeur du groupe affiché
#   library.filtered?   # une recherche ou un filtre est-il actif ?
#
# Les filtres se combinent : un OU à l'intérieur d'un groupe (PDF ou lien), un ET entre les
# groupes et la recherche (PDF ou lien, ET étiquette « diagnostic », ET nom contenant « dossier »).
# Les compteurs des raccourcis portent sur toutes les pièces du projet, sans tenir compte des filtres.
class Library
  # Groupes de raccourcis (colonnes de documents), le premier étant affiché par défaut
  GROUPS = %w[file_type tag].freeze
  # Paramètre d'URL de chaque groupe
  FILTERS = { "file_type" => :file_types, "tag" => :tags }.freeze

  attr_reader :project, :query, :file_types, :tags, :group

  def initialize(project, query: nil, file_types: nil, tags: nil, group: nil)
    @project = project
    @query = query.to_s.strip
    @file_types = Array(file_types).compact_blank.uniq
    @tags = Array(tags).compact_blank.uniq
    @group = GROUPS.include?(group) ? group : GROUPS.first
  end

  def documents
    @documents ||= pieces.search(query).with_file_types(file_types).with_tags(tags)
                         .order(Document.arel_table[:received_at].desc.nulls_last, :name)
  end

  def shortcuts
    counts(group)
  end

  # Nombre de pièces par valeur d'un groupe, les plus nombreuses d'abord
  def counts(column)
    return {} unless GROUPS.include?(column)

    pieces.where.not(column => [nil, ""]).group(column).count
          .sort_by { |value, count| [-count, value] }.to_h
  end

  # Valeurs choisies dans un groupe
  def selected(column)
    column == "file_type" ? file_types : tags
  end

  def filtered?
    query.present? || file_types.any? || tags.any?
  end

  def total
    @total ||= pieces.count
  end

  private

  def pieces
    project.documents.pieces
  end
end
