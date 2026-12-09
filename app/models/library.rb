# Bibliothèque d'un projet : ses pièces, filtrées par nom, type de fichier et étiquette (maquette V4).
#
#   library = Library.new(project, query: "prêt", file_type: "pdf", tag: nil, group: "tag")
#   library.documents   # pièces filtrées, les plus récentes d'abord, les non datées à la fin
#   library.shortcuts   # { "contrat et acte" => 2, "diagnostic" => 0 } pour le groupe affiché
#   library.filtered?   # une recherche ou un filtre est-il actif ?
#
# Un seul filtre par groupe : un type de fichier ET une étiquette ET une recherche par nom.
# Le compteur d'un raccourci dit combien de pièces il afficherait, compte tenu de la recherche
# et du filtre de l'autre groupe.
class Library
  # Groupes de raccourcis (colonnes de documents), le premier étant affiché par défaut
  GROUPS = %w[file_type tag].freeze

  attr_reader :project, :query, :file_type, :tag, :group

  def initialize(project, query: nil, file_type: nil, tag: nil, group: nil)
    @project = project
    @query = query.to_s.strip
    @file_type = file_type.presence
    @tag = tag.presence
    @group = GROUPS.include?(group) ? group : GROUPS.first
  end

  def documents
    @documents ||= filtered_pieces
                   .includes(:email, file_attachment: :blob, versions: [:email, { file_attachment: :blob }])
                   .order(Document.arel_table[:received_at].desc.nulls_last, :name)
  end

  def shortcuts
    counts(group)
  end

  # Chaque valeur d'un groupe et le nombre de pièces qu'elle afficherait avec les autres filtres
  def counts(column)
    return {} unless GROUPS.include?(column)

    matching = filtered_pieces(except: column).group(column).count
    values(column).index_with { |value| matching.fetch(value, 0) }
  end

  # Valeurs d'un groupe présentes dans le projet, les plus fréquentes d'abord
  def values(column)
    return [] unless GROUPS.include?(column)

    pieces.where.not(column => [nil, ""]).group(column).count
          .sort_by { |value, count| [-count, value] }.map(&:first)
  end

  # Valeur choisie dans un groupe, ou nil
  def selected(column)
    column == "file_type" ? file_type : tag
  end

  def filtered?
    query.present? || file_type.present? || tag.present?
  end

  def total
    @total ||= pieces.count
  end

  private

  # Pièces acceptées (#172) : une pièce en attente ou refusée n'est pas dans la Bibliothèque
  def pieces
    project.documents.in_library
  end

  # Pièces qui passent la recherche et les filtres, sauf éventuellement celui d'un groupe
  def filtered_pieces(except: nil)
    scope = pieces.search(query)
    scope = scope.where(file_type: file_type) if file_type && except != "file_type"
    scope = scope.where(tag: tag) if tag && except != "tag"
    scope
  end
end
