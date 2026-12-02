# Annuaire d'un projet : ses contacts, avec le nombre de mails échangés et la date du dernier
# échange, et leurs organisations. Les compteurs sont calculés à chaque affichage, à partir des
# mails rattachés au projet (hors mails ignorés) : ils suivent donc chaque nouveau mail.
class Directory
  # Nombre de sujets récents montrés sur la carte d'une organisation
  TOPICS_PER_ORGANIZATION = 3

  Row = Data.define(:contact, :emails) do
    def mail_count = emails.size
    def last_exchange_at = emails.filter_map(&:sent_at).max
  end

  Organization = Data.define(:name, :rows, :emails) do
    def mail_count = emails.size
    def people_count = rows.size
    def last_exchange_at = emails.filter_map(&:sent_at).max

    def topics
      emails.sort_by { |email| email.sent_at || Time.zone.at(0) }.reverse
            .map(&:topic).compact_blank.uniq.first(TOPICS_PER_ORGANIZATION)
    end
  end

  attr_reader :project

  def initialize(project)
    @project = project
  end

  # Les contacts, du plus récent échange au plus ancien ; ceux sans mail à la fin, par nom
  def rows
    @rows ||= project.contacts
                     .map { |contact| Row.new(contact: contact, emails: emails_of(contact)) }
                     .sort_by { |row| row_order(row) }
  end

  # Les organisations, de la plus active à la moins active ; les contacts sans organisation à la fin
  def organizations
    @organizations ||= rows.group_by { |row| row.contact.organization.presence }
                           .map { |name, org_rows| organization(name, org_rows) }
                           .sort_by { |org| [org.name ? 0 : 1, -org.mail_count, org.name.to_s] }
  end

  def empty?
    rows.empty?
  end

  private

  def row_order(row)
    [row.last_exchange_at ? 0 : 1, -row.last_exchange_at.to_i, row.contact.display_name.downcase]
  end

  def organization(name, org_rows)
    Organization.new(name: name, rows: org_rows, emails: org_rows.flat_map(&:emails).uniq)
  end

  def emails_of(contact)
    contact.address ? emails_by_address.fetch(contact.address, []) : []
  end

  def emails_by_address
    @emails_by_address ||= project.emails.where(ignored_at: nil)
                                  .select(:id, :subject, :sent_at, :from_address, :to_addresses, :cc_addresses)
                                  .each_with_object(Hash.new { |hash, key| hash[key] = [] }) do |email, index|
                                    email.addresses.each { |address| index[address] << email }
                                  end
  end
end
