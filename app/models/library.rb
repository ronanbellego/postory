# Bibliothèque d'un projet : ses pièces, filtrées par nom, type de fichier et étiquette, en tableau ou en cartes.
#
#   library = Library.new(project, query: "prêt", file_type: ["pdf", "image"], tag: [], view: "cards")
#   library.documents         # pièces filtrées, les plus récentes d'abord, les non datées à la fin
#   library.counts("tag")     # { "contrat et acte" => 2, "diagnostic" => 0 }
#   library.filtered?         # une recherche ou un filtre est-il actif ?
#
# Plusieurs valeurs par groupe, qui s'additionnent (PDF OU image) ; les groupes et la recherche se combinent
# (type de fichier ET étiquette ET nom). Le compteur d'une étiquette de filtre dit combien de pièces elle
# afficherait, compte tenu de la recherche et du filtre de l'autre groupe.
class Library
  # Groupes de filtres (colonnes de documents), affichés dans cet ordre
  GROUPS = %w[file_type tag].freeze
  # Vues de la Bibliothèque, la première par défaut
  VIEWS = %w[table cards].freeze

  attr_reader :project, :query, :file_type, :tag, :view

  def initialize(project, query: nil, file_type: nil, tag: nil, view: nil)
    @project = project
    @query = query.to_s.strip
    @file_type = Array(file_type).compact_blank.uniq
    @tag = Array(tag).compact_blank.uniq
    @view = VIEWS.include?(view) ? view : VIEWS.first
  end

  def documents
    @documents ||= filtered_pieces
                   .includes(:email, file_attachment: :blob, versions: [:email, { file_attachment: :blob }])
                   .order(Document.arel_table[:received_at].desc.nulls_last, :name)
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

  # Valeurs choisies dans un groupe (aucune : pas de filtre)
  def selected(column)
    column == "file_type" ? file_type : tag
  end

  def selected?(column, value)
    selected(column).include?(value)
  end

  def filtered?
    query.present? || file_type.present? || tag.present?
  end

  def total
    @total ||= pieces.count
  end

  private

  # Pièces acceptées seulement (#172)
  def pieces
    project.documents.in_library
  end

  # Pièces qui passent la recherche et les filtres, sauf éventuellement celui d'un groupe
  def filtered_pieces(except: nil)
    scope = pieces.search(query)
    scope = scope.where(file_type: file_type) if file_type.any? && except != "file_type"
    scope = scope.where(tag: tag) if tag.any? && except != "tag"
    scope
  end
end
