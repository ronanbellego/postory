# Projet de démonstration : Léa achète un appartement.
#
# Le seed est idempotent : on peut le relancer (bin/rails db:seed) sans créer de doublons.
# Les adresses utilisent le domaine réservé .example, qui ne peut appartenir à personne.

puts "Seed : projet de démonstration de Léa"

# Utilisatrice
########################################
# Le mot de passe de démo est remis à chaque passage : une base créée avec un ancien seed
# (mot de passe « postory-demo ») permet ainsi de se connecter. Le compte est confirmé et déverrouillé.
DEMO_PASSWORD = "Postory-Demo-2026!".freeze
lea = User.find_or_initialize_by(email: "lea@postory.example")
lea.first_name ||= "Léa"
lea.password = DEMO_PASSWORD unless lea.persisted? && lea.valid_password?(DEMO_PASSWORD)
lea.skip_confirmation! unless lea.confirmed?
lea.unlock_access! if lea.access_locked?
lea.save! if lea.changed?

# Projet
########################################
project = lea.projects.find_by(title: "Achat de l'appartement rue des Lilas") ||
          Project.create!(title: "Achat de l'appartement rue des Lilas", kind: "achat_immo", status: "active")
Membership.find_or_create_by!(user: lea, project: project) { |membership| membership.role = "owner" }

# Annuaire
########################################
contacts = {
  notaire: { address: "claire.dubois@etude-dubois.example", name: "Claire Dubois",
             organization: "Étude Dubois & Associés", phone: "04 72 00 00 01", role: "Notaire", tag: "notaire" },
  agence: { address: "julien.morel@agence-lilas.example", name: "Julien Morel",
            organization: "Agence des Lilas", phone: "04 72 00 00 02", role: "Agent immobilier", tag: "agence" },
  banque: { address: "sophie.bernard@banque-horizon.example", name: "Sophie Bernard",
            organization: "Banque Horizon", phone: "04 72 00 00 03", role: "Conseillère crédit", tag: "banque" },
  diagnostics: { address: "contact@diag-habitat.example", name: "Marc Petit",
                 organization: "Diag Habitat", phone: "04 72 00 00 04", role: "Diagnostiqueur", tag: "diagnostics" }
}.transform_values do |attributes|
  project.contacts.find_or_create_by!(address: attributes[:address]) do |contact|
    contact.assign_attributes(attributes.merge(reviewed_at: Time.zone.parse("2026-11-02 09:00")))
  end
end

# Mails rattachés, avec leur fichier .eml
########################################
emails_data = {
  offre: { contact: :agence, sent_at: "2026-10-02 18:12", subject: "Votre offre est acceptée",
           body: "Bonjour Léa,\n\nBonne nouvelle : les vendeurs acceptent votre offre à 285 000 €. " \
                 "Je transmets le dossier à Maître Dubois pour préparer le compromis.\n\nJulien Morel" },
  compromis: { contact: :notaire, sent_at: "2026-10-14 10:30", subject: "Projet de compromis de vente",
               cc: [:agence],
               body: "Madame,\n\nVeuillez trouver ci-joint le projet de compromis. " \
                     "La signature est prévue le 20 octobre à 14 h à l'étude.\n\nClaire Dubois, notaire" },
  compromis_corrige: { contact: :notaire, sent_at: "2026-10-17 16:05", subject: "Compromis corrigé",
                       in_reply_to: :compromis,
                       body: "Madame,\n\nVoici le compromis corrigé, avec la date de fin de la condition " \
                             "suspensive de prêt au 15 décembre.\n\nClaire Dubois, notaire" },
  diagnostics: { contact: :diagnostics, sent_at: "2026-10-09 11:45", subject: "Dossier de diagnostics techniques",
                 body: "Bonjour,\n\nVous trouverez ci-joint le dossier de diagnostics (DPE classe C, " \
                       "amiante et électricité).\n\nMarc Petit" },
  offre_pret: { contact: :banque, sent_at: "2026-11-24 09:20", subject: "Votre offre de prêt",
                body: "Bonjour Léa,\n\nVotre prêt de 230 000 € sur 25 ans est accordé. L'offre définitive " \
                      "vous parviendra d'ici le 10 décembre. Merci de m'envoyer vos trois derniers " \
                      "bulletins de salaire.\n\nSophie Bernard" }
}

emails = {}

# rubocop:disable-next Metrics/BlockLength
emails_data.each do |key, data|
  sender = contacts.fetch(data[:contact])
  message_id = "<#{key.to_s.dasherize}@postory.example>"

  email = lea.emails.find_or_create_by!(message_id: message_id) do |record|
    record.assign_attributes(
      from_address: sender.address,
      from_name: sender.name,
      to_addresses: [lea.email],
      cc_addresses: Array(data[:cc]).map { |cc| contacts.fetch(cc).address },
      subject: data[:subject],
      body_text: data[:body],
      sent_at: Time.zone.parse(data[:sent_at]),
      in_reply_to: data[:in_reply_to] && "<#{data[:in_reply_to].to_s.dasherize}@postory.example>"
    )
  end

  unless email.raw.attached?
    eml = Mail.new do
      from "#{sender.name} <#{sender.address}>"
      to email.to_addresses
      cc email.cc_addresses if email.cc_addresses.any?
      subject email.subject
      date email.sent_at
      message_id email.message_id
      in_reply_to email.in_reply_to if email.in_reply_to
      body email.body_text
    end
    eml.charset = "UTF-8"
    email.raw.attach(io: StringIO.new(eml.to_s), filename: "#{key}.eml", content_type: "message/rfc822")
  end

  ProjectEmail.find_or_create_by!(project: project, email: email) { |link| link.added_by = lea }
  emails[key] = email
end

# Bibliothèque : pièces et versions
########################################
def demo_document(project, name:, **attributes)
  project.documents.find_or_create_by!(checksum: Digest::SHA256.hexdigest(name)) do |document|
    document.assign_attributes(name: name, **attributes)
  end
end

compromis_v1 = demo_document(project, name: "Compromis de vente (projet).pdf", file_type: "pdf",
                                      tag: "contrat et acte", email: emails[:compromis],
                                      received_at: emails[:compromis].sent_at)
demo_document(project, name: "Compromis de vente (corrigé).pdf", file_type: "pdf", tag: "contrat et acte",
                       email: emails[:compromis_corrige], received_at: emails[:compromis_corrige].sent_at,
                       original: compromis_v1, note: "Condition suspensive de prêt portée au 15 décembre.")
demo_document(project, name: "Dossier de diagnostics techniques.pdf", file_type: "pdf", tag: "diagnostic",
                       email: emails[:diagnostics], received_at: emails[:diagnostics].sent_at)
demo_document(project, name: "Accord de principe de prêt.pdf", file_type: "pdf", tag: "offre de prêt",
                       email: emails[:offre_pret], received_at: emails[:offre_pret].sent_at)
demo_document(project, name: "Annonce de l'appartement", file_type: "lien", tag: "plans et photos",
                       url: "https://agence-lilas.example/annonces/rue-des-lilas")

# PDF d'une page, écrit à la main (sans gem) : un titre et une mention de démonstration, en Helvetica.
# Le texte est encodé en Windows-1252 pour garder les accents.
def demo_pdf(title)
  lines = [[title, 18, 760], ["Document de démonstration #{Rails.configuration.x.app_name} : son contenu est fictif.", 11, 730]]
  text = lines.map do |line, size, y|
    escaped = line.encode("Windows-1252").b.gsub(/[\\()]/) { |char| "\\#{char}" }
    "BT /F1 #{size} Tf 56 #{y} Td (".b + escaped + ") Tj ET".b
  end.join("\n".b)
  objects = ["<< /Type /Catalog /Pages 2 0 R >>",
             "<< /Type /Pages /Kids [3 0 R] /Count 1 >>",
             "<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595 842] /Contents 4 0 R " \
             "/Resources << /Font << /F1 5 0 R >> >> >>",
             "<< /Length #{text.bytesize} >>\nstream\n".b + text + "\nendstream".b,
             "<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica /Encoding /WinAnsiEncoding >>"]
  pdf = "%PDF-1.4\n".b
  offsets = objects.each_with_index.map do |object, index|
    offset = pdf.bytesize
    pdf << "#{index + 1} 0 obj\n".b << object.b << "\nendobj\n".b
    offset
  end
  xref = pdf.bytesize
  pdf << "xref\n0 #{objects.size + 1}\n0000000000 65535 f \n".b
  offsets.each { |offset| pdf << format("%010d 00000 n \n", offset).b }
  pdf << "trailer\n<< /Size #{objects.size + 1} /Root 1 0 R >>\nstartxref\n#{xref}\n%%EOF\n".b
end

# Chaque pièce PDF reçoit son fichier, s'il ne l'a pas déjà : on peut l'ouvrir ou le télécharger.
# Les extractions manquantes sont ensuite mises en file d'attente.
project.documents.where(file_type: "pdf").find_each do |document|
  unless document.file.attached?
    document.file.attach(
      io: StringIO.new(demo_pdf(document.name.delete_suffix(".pdf"))),
      filename: document.name,
      content_type: "application/pdf"
    )
  end

  if %w[pending failed].include?(document.extraction_status)
    ExtractDocumentTextJob.perform_later(document.id)
  end
end

# Timeline : événements et tâches
########################################
# Les éléments sont retrouvés par leur titre puis mis à jour : relancer le seed corrige
# aussi les données d'une version précédente (anciens types milestone, todo et waiting,
# devenus event et task ; attentes renommées avec le préfixe « Attente : »).
# Une tâche dont le titre commence par « Attente : » est une attente (bloc « En attente ») :
# starts_on est la date de la demande, ends_on la date à laquelle on attend la réponse.
{
  "Offre de prêt définitive" => "Attente : Offre de prêt définitive",
  "Projet d'acte de vente" => "Attente : Projet d'acte de vente"
}.each do |former, current|
  # update_columns : l'ancien type (waiting) est corrigé juste après, par la boucle suivante
  project.events.find_by(title: former)&.update_columns(title: current) unless project.events.exists?(title: current)
end

[
  { kind: "event", phase: "Offre et compromis", title: "Offre acceptée", starts_on: "2026-10-02",
    contact: :agence, email: :offre },
  { kind: "event", phase: "Offre et compromis", title: "Signature du compromis", starts_on: "2026-10-20",
    contact: :notaire, email: :compromis },
  { kind: "event", phase: "Offre et compromis", title: "Délai de rétractation", starts_on: "2026-10-21",
    ends_on: "2026-10-30" },
  { kind: "event", phase: "Financement", title: "Instruction du prêt", starts_on: "2026-11-02",
    ends_on: "2026-12-10", contact: :banque },
  { kind: "event", phase: "Financement", title: "Fin de la condition suspensive de prêt",
    starts_on: "2026-12-15", email: :compromis_corrige },
  { kind: "event", phase: "Signature de l'acte", title: "Signature de l'acte authentique",
    starts_on: "2027-01-15", contact: :notaire },
  { kind: "task", phase: "Offre et compromis", title: "Signer le compromis", ends_on: "2026-10-20",
    status: "done", contact: :notaire },
  { kind: "task", phase: "Signature de l'acte", title: "Envoyer le RIB au notaire", ends_on: "2026-11-27",
    status: "open", contact: :notaire },
  { kind: "task", phase: "Financement", title: "Envoyer les trois derniers bulletins de salaire à la banque",
    ends_on: "2026-12-05", status: "open", contact: :banque, email: :offre_pret },
  { kind: "task", phase: "Signature de l'acte", title: "Souscrire l'assurance habitation",
    ends_on: "2027-01-10", status: "open" },
  { kind: "task", phase: "Financement", title: "Attente : Offre de prêt définitive", starts_on: "2026-11-24",
    ends_on: "2026-12-10", status: "open", contact: :banque, email: :offre_pret },
  { kind: "task", phase: "Signature de l'acte", title: "Attente : Projet d'acte de vente", starts_on: "2026-11-16",
    ends_on: "2026-12-20", status: "open", contact: :notaire }
].each do |data|
  event = project.events.find_or_initialize_by(title: data[:title])
  event.update!(
    kind: data[:kind],
    phase: data[:phase],
    starts_on: data[:starts_on],
    ends_on: data[:ends_on],
    status: data[:status],
    contact: data[:contact] && contacts.fetch(data[:contact]),
    email: data[:email] && emails.fetch(data[:email])
  )
end

puts "  Connexion : lea@postory.example / Postory-Demo-2026!"
puts "  #{project.contacts.count} contacts, #{project.emails.count} mails, " \
     "#{project.documents.count} pièces, #{project.events.count} événements"
