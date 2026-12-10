# Pièces jointes et contacts à valider d'un projet (#172), rangés sous le mail qui les apporte : rien n'entre dans
# la Bibliothèque ni dans l'Annuaire sans validation.
#   reviews = PendingReviews.new(project)
#   reviews.pieces_for(email)    # pièces jointes du mail en attente
#   reviews.contacts_for(email)  # nouveaux contacts apparus dans le projet avec ce mail
#   reviews.count                # à ajouter au nombre de suggestions de l'agent à examiner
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

  def contacts_for(email)
    contacts_by_email.fetch(email.id, [])
  end

  def count
    pieces_by_email.values.sum(&:size) + contacts_by_email.values.sum(&:size)
  end

  # Accepte les pièces et les contacts à valider d'un mail, ou de tout le projet ; renvoie leur nombre
  def accept!(email: nil)
    pieces = email ? pieces_for(email) : pieces_by_email.values.flatten
    contacts = email ? contacts_for(email) : contacts_by_email.values.flatten
    ActiveRecord::Base.transaction do
      pieces.each { |piece| piece.review!("accepted") }
      contacts.each { |contact| contact.review!("accepted") }
    end
    pieces.size + contacts.size
  end

  private

  def emails
    @emails ||= project.emails.order(:sent_at, :id).to_a
  end

  def pieces_by_email
    @pieces_by_email ||= project.documents.pending.where(email_id: emails.map(&:id))
                                .where.not(id: cited_document_ids).order(:name, :id).group_by(&:email_id)
  end

  def cited_document_ids
    project.suggestions.pending.where.not(document_id: nil).select(:document_id)
  end

  # Un contact se valide sous le premier mail du projet où son adresse apparaît
  def contacts_by_email
    @contacts_by_email ||= project.contacts.pending.order(:name, :address).to_a.each_with_object({}) do |contact, by|
      email = emails.find { |candidate| candidate.addresses.include?(contact.address) }
      (by[email.id] ||= []) << contact if email
    end
  end
end
