# Crée les contacts d'un projet à partir des en-têtes d'un mail rattaché : l'expéditeur, les
# destinataires et les copies. Les adresses des membres du projet ne sont pas des interlocuteurs.
# Un contact créé ainsi entre directement dans l'Annuaire, sans validation (#253). Un contact existant n'est pas
# modifié, sauf pour recevoir le nom de l'expéditeur s'il n'en avait pas : un contact refusé avant #253 ne revient
# donc pas au mail suivant.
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
    contact.organization = Contact.organization_for(address) if contact.new_record?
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
