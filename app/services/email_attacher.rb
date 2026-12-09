# Rattache un mail à un projet (#13, #18) et range ses pièces jointes dans la Bibliothèque du projet. Un mail
# rattaché une seconde fois ne bouge pas (#15), et un mail retiré à la main (« Retirer de ce projet ») n'est
# jamais rattaché de nouveau. Les contacts suivent, par le rappel de ProjectEmail.
class EmailAttacher
  # attachments : les pièces jointes lues par EmailParser, pour ne pas relire le fichier .eml quand l'import vient
  # de le lire ; sinon elles sont relues dans le fichier .eml du mail
  def initialize(email, project, source:, added_by: nil, attachments: nil)
    @email = email
    @project = project
    @source = source
    @added_by = added_by
    @attachments = attachments
  end

  # Vrai si le mail vient d'être rattaché
  def call
    link = @project.project_emails.find_or_initialize_by(email: @email)
    return false if link.persisted?

    link.update!(source: @source, added_by: @added_by)
    file_attachments
    true
  rescue ActiveRecord::RecordNotUnique
    false
  end

  private

  # Chaque pièce jointe devient un document du projet (EmailParser écarte déjà les images intégrées au corps),
  # en attente de validation avant d'entrer dans la Bibliothèque (#172). Un fichier déjà présent dans le projet
  # (même empreinte) n'est pas rangé deux fois : une pièce refusée ne revient pas.
  def file_attachments
    attachments.each do |file|
      checksum = Digest::SHA256.hexdigest(file.content)
      next if @project.documents.exists?(checksum:)

      document = @project.documents.create!(name: file.filename, file_type: file_type(file.filename),
                                            email: @email, received_at: @email.sent_at, checksum:,
                                            status: "pending")
      document.file.attach(io: StringIO.new(file.content), filename: file.filename, content_type: file.content_type)
      ExtractDocumentTextJob.perform_later(document.id)
    end
  end

  def file_type(filename)
    File.extname(filename.to_s).delete_prefix(".").downcase.presence
  end

  def attachments
    @attachments ||= @email.raw.attached? ? EmailParser.new(@email.raw.download).call.attachments : []
  rescue EmailParser::Malformed
    []
  end
end
