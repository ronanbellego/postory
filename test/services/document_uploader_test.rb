require "test_helper"

class DocumentUploaderTest < ActiveSupport::TestCase
  include ActiveJob::TestHelper

  setup do
    @project = Project.create!(title: "Achat appartement")
  end

  test "stores the file as a piece of the project, with its fingerprint, and extracts its text" do
    document = nil
    assert_enqueued_jobs(1, only: ExtractDocumentTextJob) do
      document = DocumentUploader.new(@project, file: upload, tag: " Diagnostic ", note: " DPE ").call
    end

    assert document.persisted?
    assert_equal ["diagnostic.pdf", "pdf", "diagnostic", "DPE"], [document.name, document.file_type, document.tag, document.note]
    assert_equal Digest::SHA256.hexdigest(file_fixture("documents/diagnostic.pdf").read), document.checksum
    assert_equal "application/pdf", document.file.content_type
  end

  test "refuses a missing file, a file too large or a file already in the project" do
    assert_equal ["Choisissez un fichier."], DocumentUploader.new(@project, file: nil).call.errors.full_messages

    DocumentUploader.new(@project, file: upload).call
    assert_equal ["Ce fichier est déjà dans la Bibliothèque."],
                 DocumentUploader.new(@project, file: upload).call.errors.full_messages

    large = upload
    large.define_singleton_method(:size) { DocumentUploader::MAX_SIZE + 1 }
    assert_equal ["Le fichier dépasse 25 Mo."], DocumentUploader.new(Project.create!(title: "Autre"), file: large)
                                                                  .call.errors.full_messages
  end

  private

  def upload
    Rack::Test::UploadedFile.new(file_fixture("documents/diagnostic.pdf"), "application/pdf")
  end
end
