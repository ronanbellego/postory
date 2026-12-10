# Crée les contacts d'un projet à partir des en-têtes d'un mail rattaché : l'expéditeur, les
# destinataires et les copies. Les adresses des membres du projet ne sont pas des interlocuteurs.
# Un contact créé ainsi est en attente : il n'entre dans l'Annuaire qu'une fois accepté, sous son mail dans la
# Timeline ou dans la fenêtre du mail (#172). Un contact existant, même refusé, n'est pas modifié, sauf pour
# recevoir le nom de l'expéditeur s'il n'en avait pas : un refus ne revient donc pas au mail suivant.
class ContactExtractor
  def initialize(project, email)
    @project = project
    @email = email
  end

  def call
    (@email.addresses - member_addresses).map { |address| contact_for(address) }
  end

  private

  def contact_for(address)
    contact = @project.contacts.find_or_initialize_by(address: address)
    if contact.new_record?
      contact.organization = Contact.organization_for(address)
      contact.status = "pending"
    end
    contact.name = @email.from_name if contact.name.blank? && sender?(address)
    contact.save! if contact.changed?
    contact
  end

  def sender?(address)
    address == @email.from_address && @email.from_name.present?
  end

  def member_addresses
    @project.users.pluck(:email).map { |address| address.strip.downcase }
  end
end
