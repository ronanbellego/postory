# Toile des échanges d'un projet (#30) : chaque contact est un nœud, chaque paire de contacts qui a
# échangé est reliée par un trait dont l'épaisseur suit le nombre de mails. Un mail relie son
# expéditeur à chacun de ses destinataires, copies comprises ; deux destinataires d'un même mail ne
# sont pas reliés entre eux. Les mails ignorés ne comptent pas.
#
# Pour rester lisible, la toile garde les MAX_NODES contacts les plus actifs. Le plus relié est au
# centre ; les autres sont répartis sur une ellipse, groupés par organisation. Les positions sont en
# pourcentage de la surface de la toile.
class ExchangeWeb
  MAX_NODES = 12
  # Rayons de l'ellipse, en pourcentage de la largeur et de la hauteur
  RADIUS_X = 38
  RADIUS_Y = 37

  Node = Data.define(:contact, :mail_count, :x, :y) do
    def center? = x == 50 && y == 50
  end

  Link = Data.define(:source, :target, :mail_count)

  attr_reader :project

  def initialize(project)
    @project = project
  end

  def nodes
    @nodes ||= place(kept_contacts)
  end

  # Les traits entre les nœuds de la toile, du plus épais au plus fin
  def links
    @links ||= begin
      by_id = nodes.index_by { |node| node.contact.id }
      kept = pair_counts.filter_map do |(first_id, second_id), count|
        source = by_id[first_id]
        target = by_id[second_id]
        Link.new(source:, target:, mail_count: count) if source && target
      end
      kept.sort_by { |link| -link.mail_count }
    end
  end

  def empty?
    links.empty?
  end

  # Nombre de contacts qui ont échangé, y compris ceux que la toile n'affiche pas
  def active_contact_count
    mail_counts.count { |_id, count| count.positive? }
  end

  def truncated?
    active_contact_count > nodes.size
  end

  # Épaisseur d'un trait en pixels : de 1,2 px pour un mail à 7 px pour la paire la plus active
  def stroke_width(link)
    max = links.first&.mail_count.to_i
    return 1.2 if max <= 1

    (1.2 + (5.8 * (link.mail_count - 1) / (max - 1))).round(1)
  end

  private

  def contacts_by_address
    @contacts_by_address ||= project.contacts.where.not(address: nil).index_by(&:address)
  end

  def emails
    @emails ||= project.emails.where(ignored_at: nil).select(:id, :from_address, :to_addresses, :cc_addresses).to_a
  end

  # Nombre de mails par paire de contacts (identifiants triés), chaque mail comptant une fois par paire
  def pair_counts
    @pair_counts ||= emails.each_with_object(Hash.new(0)) do |email, counts|
      sender = contacts_by_address[email.from_address]
      next unless sender

      recipients = (email.to_addresses + email.cc_addresses).uniq.filter_map { |address| contacts_by_address[address] }
      recipients.reject { |contact| contact == sender }.each do |recipient|
        counts[[sender.id, recipient.id].sort] += 1
      end
    end
  end

  # Nombre de mails échangés par contact, tous partenaires confondus
  def mail_counts
    @mail_counts ||= pair_counts.each_with_object(Hash.new(0)) do |((first_id, second_id), count), totals|
      totals[first_id] += count
      totals[second_id] += count
    end
  end

  # Les contacts les plus actifs, le plus actif en premier
  def kept_contacts
    contacts = contacts_by_address.values.index_by(&:id)
    mail_counts.sort_by { |id, count| [-count, contacts[id].display_name.downcase] }
               .first(MAX_NODES)
               .map { |id, count| [contacts[id], count] }
  end

  def place(contacts_with_counts)
    return [] if contacts_with_counts.empty?

    (center_contact, center_count), *others = contacts_with_counts
    others = others.sort_by { |contact, count| [contact.organization.to_s.downcase, -count] }
    [Node.new(contact: center_contact, mail_count: center_count, x: 50, y: 50)] +
      others.each_with_index.map do |(contact, count), index|
        angle = (2 * Math::PI * index / others.size) - (Math::PI / 2)
        Node.new(contact:, mail_count: count,
                 x: (50 + (RADIUS_X * Math.cos(angle))).round(1), y: (50 + (RADIUS_Y * Math.sin(angle))).round(1))
      end
  end
end
