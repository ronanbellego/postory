# Pièces jointes à valider d'un projet (#172), rangées sous le mail qui les apporte : rien n'entre dans la
# Bibliothèque sans validation. Les contacts tirés des en-têtes entrent dans l'Annuaire sans validation (#253).
#   reviews = PendingReviews.new(project)
#   reviews.pieces_for(email)    # pièces jointes du mail en attente
#   reviews.count                # éléments à valider, comptés à part des suggestions de l'agent (#249)
#   reviews.accept!(email:)      # « Tout accepter » d'un mail, ou du projet sans email
# Une pièce citée par une suggestion de l'agent en attente n'est proposée qu'une fois, par cette suggestion.
class PendingReviews
  attr_reader :project

  def initialize(project)
    @project = project
  end

  def pieces_for(email)
    pieces_by_email.fetch(email.id, [])
  end

  def count
    pieces_by_email.values.sum(&:size)
  end

  # Accepte les pièces à valider d'un mail, ou de tout le projet ; renvoie leur nombre
  def accept!(email: nil)
    pieces = email ? pieces_for(email) : pieces_by_email.values.flatten
    ActiveRecord::Base.transaction { pieces.each { |piece| piece.review!("accepted") } }
    pieces.size
  end

  private

  def pieces_by_email
    @pieces_by_email ||= project.documents.pending.where(email_id: project.emails.select("emails.id"))
                                .where.not(id: cited_document_ids).order(:name, :id).group_by(&:email_id)
  end

  def cited_document_ids
    project.suggestions.pending.where.not(document_id: nil).select(:document_id)
  end
end
