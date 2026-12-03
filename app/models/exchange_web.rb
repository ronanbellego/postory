# Toile des échanges d'un projet (#30) : chaque participant est un nœud, chaque paire de participants
# qui a échangé est reliée par un trait dont l'épaisseur suit le nombre de mails. Un mail relie son
# expéditeur à chacun de ses destinataires, copies comprises ; deux destinataires d'un même mail ne
# sont pas reliés entre eux. Les mails ignorés ne comptent pas.
#
# Les participants sont les contacts du projet et ses membres : les membres ne sont pas des contacts
# (ContactExtractor les écarte), mais la plupart des échanges passent par eux.
#
# Pour rester lisible, la toile garde les MAX_NODES participants les plus actifs. Le plus relié est
# au centre ; les autres sont répartis sur une ellipse, groupés par organisation. Les positions sont
# en pourcentage de la surface de la toile.
class ExchangeWeb
  MAX_NODES = 12
  # Rayons de l'ellipse, en pourcentage de la largeur et de la hauteur
  RADIUS_X = 38
  RADIUS_Y = 37

  # Un contact (contact rempli) ou un membre du projet (user rempli)
  Participant = Data.define(:key, :name, :contact, :user) do
    def member? = !user.nil?
    def organization = contact&.organization
  end

  Node = Data.define(:participant, :mail_count, :x, :y) do
    def center? = x == 50 && y == 50
  end

  Link = Data.define(:source, :target, :mail_count)

  attr_reader :project

  # emails : les mails non ignorés du projet, s'ils sont déjà chargés (par l'Annuaire)
  def initialize(project, emails: nil)
    @project = project
    @emails = emails
  end

  def nodes
    @nodes ||= place(kept_participants)
  end

  # Les traits entre les nœuds de la toile, du plus épais au plus fin
  def links
    @links ||= begin
      by_key = nodes.index_by { |node| node.participant.key }
      kept = pair_counts.filter_map do |(first_key, second_key), count|
        source = by_key[first_key]
        target = by_key[second_key]
        Link.new(source:, target:, mail_count: count) if source && target
      end
      kept.sort_by { |link| -link.mail_count }
    end
  end

  def empty?
    links.empty?
  end

  # Nombre de participants qui ont échangé, y compris ceux que la toile n'affiche pas
  def active_participant_count
    mail_counts.size
  end

  def truncated?
    active_participant_count > nodes.size
  end

  # Épaisseur d'un trait en pixels : de 1,2 px pour un mail à 7 px pour la paire la plus active
  def stroke_width(link)
    max = links.first&.mail_count.to_i
    return 1.2 if max <= 1

    (1.2 + (5.8 * (link.mail_count - 1) / (max - 1))).round(1)
  end

  private

  # Participants par adresse ; un membre l'emporte sur un contact de même adresse
  def participants_by_address
    @participants_by_address ||= contact_participants.merge(member_participants)
  end

  def contact_participants
    project.contacts.where.not(address: nil).to_h do |contact|
      [contact.address, Participant.new(key: "contact-#{contact.id}", name: contact.display_name, contact:, user: nil)]
    end
  end

  def member_participants
    project.users.to_h do |user|
      [user.email.strip.downcase,
       Participant.new(key: "user-#{user.id}", name: user.first_name.presence || user.email, contact: nil, user:)]
    end
  end

  def emails
    @emails ||= project.emails.where(ignored_at: nil).select(:id, :from_address, :to_addresses, :cc_addresses).to_a
  end

  # Nombre de mails par paire de participants (clés triées), chaque mail comptant une fois par paire
  def pair_counts
    @pair_counts ||= emails.each_with_object(Hash.new(0)) do |email, counts|
      sender = participants_by_address[email.from_address]
      next unless sender

      addresses = (email.to_addresses + email.cc_addresses).uniq
      recipients = addresses.filter_map { |address| participants_by_address[address] }
      recipients.uniq.reject { |participant| participant == sender }.each do |recipient|
        counts[[sender.key, recipient.key].sort] += 1
      end
    end
  end

  # Nombre de mails échangés par participant, tous partenaires confondus
  def mail_counts
    @mail_counts ||= pair_counts.each_with_object(Hash.new(0)) do |((first_key, second_key), count), totals|
      totals[first_key] += count
      totals[second_key] += count
    end
  end

  # Les participants les plus actifs, le plus actif en premier ; à égalité, un membre du projet passe
  # avant un contact, pour que l'utilisateur soit au centre comme dans la maquette
  def kept_participants
    by_key = participants_by_address.values.index_by(&:key)
    mail_counts.sort_by { |key, count| [-count, by_key[key].member? ? 0 : 1, by_key[key].name.downcase] }
               .first(MAX_NODES)
               .map { |key, count| [by_key[key], count] }
  end

  def place(participants_with_counts)
    return [] if participants_with_counts.empty?

    (center, center_count), *others = participants_with_counts
    others = others.sort_by { |participant, count| [participant.organization.to_s.downcase, -count] }
    [Node.new(participant: center, mail_count: center_count, x: 50, y: 50)] +
      others.each_with_index.map do |(participant, count), index|
        angle = (2 * Math::PI * index / others.size) - (Math::PI / 2)
        Node.new(participant:, mail_count: count,
                 x: (50 + (RADIUS_X * Math.cos(angle))).round(1), y: (50 + (RADIUS_Y * Math.sin(angle))).round(1))
      end
  end
end
