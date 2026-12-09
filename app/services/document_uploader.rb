# Ajoute à la Bibliothèque un fichier envoyé depuis le bouton « + » (#187). Un fichier déjà présent dans le
# projet (même empreinte) n'est pas rangé deux fois ; un fichier qui porte le nom d'une pièce en devient une
# nouvelle version (Document#attach_to_existing_piece). Le texte est extrait en arrière-plan, comme pour une
# pièce jointe.
#
#   document = DocumentUploader.new(project, file: params[:file], tag: "diagnostic", note: "").call
#   document.persisted? # sinon document.errors dit pourquoi
class DocumentUploader
  MAX_SIZE = 25.megabytes

  def initialize(project, file:, tag: nil, note: nil)
    @project = project
    @file = file
    @tag = tag.to_s.strip.downcase.presence
    @note = note.to_s.strip.presence
  end

  def call
    document = @project.documents.new(name: @file.try(:original_filename), tag: @tag, note: @note,
                                      file_type: Document.file_type_for(@file.try(:original_filename)),
                                      received_at: Time.current)
    return document if refused?(document)

    save(document)
    document
  end

  private

  def refused?(document)
    if !@file.respond_to?(:read)
      document.errors.add(:base, "Choisissez un fichier.")
    elsif @file.size > MAX_SIZE
      document.errors.add(:base, "Le fichier dépasse 25 Mo.")
    elsif @project.documents.exists?(checksum: checksum)
      document.errors.add(:base, "Ce fichier est déjà dans la Bibliothèque.")
    end
    document.errors.any?
  end

  def save(document)
    document.checksum = checksum
    Document.transaction do
      document.save!
      document.file.attach(io: StringIO.new(content), filename: @file.original_filename,
                           content_type: @file.content_type)
    end
    ExtractDocumentTextJob.perform_later(document.id)
  end

  def content
    @content ||= @file.read.tap { @file.rewind }
  end

  def checksum
    @checksum ||= Digest::SHA256.hexdigest(content)
  end
end
