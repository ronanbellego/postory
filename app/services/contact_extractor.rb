# Crée les contacts d'un projet à partir des en-têtes d'un mail rattaché : l'expéditeur, les
# destinataires et les copies. Les adresses des membres du projet ne sont pas des interlocuteurs.
# Un contact créé ainsi n'a jamais été revu (reviewed_at vide, Contact#new?) : l'Annuaire ne le signale plus
# (#114), mais les suggestions de l'agent s'en serviront.
# Un contact existant n'est pas modifié, sauf pour recevoir le nom de l'expéditeur s'il n'en avait pas.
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
