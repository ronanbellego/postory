# Annuaire d'un projet : ses contacts, avec le nombre de mails échangés et la date du dernier
# échange, et leurs organisations. Les compteurs sont calculés à chaque affichage, à partir des
# mails rattachés au projet (hors rattachements retirés) : ils suivent donc chaque nouveau mail.
class Directory
  Row = Data.define(:contact, :emails) do
    def mail_count = emails.size
    def last_exchange_at = emails.filter_map(&:sent_at).max

    # Apparition dans le projet : le premier mail où figure l'adresse du contact
    def first_email = emails.select(&:sent_at).min_by(&:sent_at) || emails.first
    def last_email = emails.select(&:sent_at).max_by(&:sent_at)

    # Les mails du contact, du plus récent au plus ancien ; ceux sans date à la fin
    def recent_emails = emails.sort_by { |email| [email.sent_at ? 0 : 1, -email.sent_at.to_i] }
  end

  # Une organisation : ses contacts, les mails échangés avec eux (sans doublon), le nombre de fils
  # de conversation et de pièces reçues par ces mails, et son site web s'il se déduit des adresses.
  Organization = Data.define(:name, :rows, :emails, :thread_count, :piece_count, :website) do
    def mail_count = emails.size
    def people_count = rows.size
    def last_exchange_at = emails.filter_map(&:sent_at).max
  end

  attr_reader :project

  def initialize(project)
    @project = project
  end

  # Les contacts, du plus récent échange au plus ancien ; ceux sans mail à la fin, par nom
  def rows
    @rows ||= project.contacts.accepted # un contact en attente ou refusé n'est pas dans l'Annuaire (#172)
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

  # Les mails rattachés au projet, chargés une fois ; la toile des échanges les reprend
  def project_emails
    @project_emails ||= project.emails
                               .select(:id, :message_id, :in_reply_to, :subject, :sent_at,
                                       :from_address, :to_addresses, :cc_addresses).to_a
  end

  private

  def row_order(row)
    [row.last_exchange_at ? 0 : 1, -row.last_exchange_at.to_i, row.contact.display_name.downcase]
  end

  def organization(name, org_rows)
    emails = org_rows.flat_map(&:emails).uniq
    Organization.new(
      name: name, rows: org_rows, emails: emails,
      thread_count: emails.map { |email| thread_keys[email.id] }.uniq.size,
      piece_count: emails.flat_map { |email| pieces_by_email.fetch(email.id, []) }.uniq.size,
      website: name && website_of(org_rows)
    )
  end

  # Le domaine le plus fréquent parmi les adresses de l'organisation, s'il peut avoir un site
  def website_of(org_rows)
    domain = org_rows.filter_map { |row| Contact.website_domain_for(row.contact.address) }.tally.max_by(&:last)&.first
    "https://#{domain}" if domain
  end

  def emails_of(contact)
    contact.address ? emails_by_address.fetch(contact.address, []) : []
  end

  def emails_by_address
    @emails_by_address ||= project_emails.each_with_object(Hash.new { |hash, key| hash[key] = [] }) do |email, index|
      email.addresses.each { |address| index[address] << email }
    end
  end

  def thread_keys
    @thread_keys ||= Email.thread_keys(project_emails)
  end

  # Pièces arrivées par chaque mail ; les versions d'une même pièce comptent pour une
  def pieces_by_email
    @pieces_by_email ||= project.documents.where.not(email_id: nil)
                                .pluck(:email_id, Arel.sql("COALESCE(original_id, id)"))
                                .group_by(&:first).transform_values { |pairs| pairs.map(&:last) }
  end
end
