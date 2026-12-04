# Rattache un mail à un projet (#13, #18) et range ses pièces jointes dans la Bibliothèque du projet. Un mail
# rattaché une seconde fois ne bouge pas (#15), et un mail retiré à la main (« Retirer de ce projet ») n'est
# jamais rattaché de nouveau. Les contacts suivent, par le rappel de ProjectEmail.
class EmailAttacher
  # mail : le mail décodé (Mail::Message), pour ne pas relire le fichier .eml quand l'import vient de le lire
  def initialize(email, project, source:, added_by: nil, mail: nil)
    @email = email
    @project = project
    @source = source
    @added_by = added_by
    @mail = mail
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

  # Chaque pièce jointe devient un document du projet ; une image intégrée au corps (un logo de signature)
  # n'en est pas une, et un fichier déjà présent dans le projet (même empreinte) n'est pas rangé deux fois
  def file_attachments
    mail.attachments.reject(&:inline?).each do |part|
      content = part.decoded
      checksum = Digest::SHA256.hexdigest(content)
      next if @project.documents.exists?(checksum:)

      document = @project.documents.create!(name: part.filename, file_type: file_type(part.filename),
                                            email: @email, received_at: @email.sent_at, checksum:)
      document.file.attach(io: StringIO.new(content), filename: part.filename, content_type: part.mime_type)
    end
  end

  def file_type(filename)
    File.extname(filename.to_s).delete_prefix(".").downcase.presence
  end

  def mail
    @mail ||= @email.raw.attached? ? Mail.new(@email.raw.download) : Mail.new
  end
end
