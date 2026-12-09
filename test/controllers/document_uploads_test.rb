require "test_helper"

# Ajouter un document à la Bibliothèque depuis le bouton « + » (#187)
class DocumentUploadsTest < ActionDispatch::IntegrationTest
  include ActiveJob::TestHelper

  setup do
    @user = User.create!(email: "lea@example.com", password: "Password-123!", confirmed_at: Time.current)
    @project = Project.create!(title: "Achat appartement")
    @project.memberships.create!(user: @user, role: "owner")
    sign_in @user
  end

  test "opens the window to add a document" do
    get new_project_document_path(@project)

    assert_response :success
    assert_select "turbo-frame#modal dialog.ps-dialog h2", "Ajouter un document"
    assert_select "form[action=?][enctype='multipart/form-data'] input[type=file][name='document[file]']",
                  project_documents_path(@project)
  end

  test "adds the file to the Library, with its tag and note, and extracts its text" do
    assert_enqueued_jobs 1, only: ExtractDocumentTextJob do
      post project_documents_path(@project), params: { document: { file: pdf, tag: "Diagnostic", note: "DPE" } },
                                             as: :turbo_stream
    end

    document = @project.documents.sole
    assert_equal ["diagnostic.pdf", "pdf", "diagnostic", "DPE"], [document.name, document.file_type, document.tag, document.note]
    assert document.file.attached?
    assert_nil document.email
    assert_equal "« diagnostic.pdf » a été ajoutée dans la Bibliothèque.", flash[:notice]
  end

  test "makes a file named like a piece its new version" do
    piece = @project.documents.create!(name: "Diagnostic.pdf", file_type: "pdf")

    post project_documents_path(@project), params: { document: { file: pdf } }

    assert_equal piece, @project.documents.order(:id).last.original
    assert_equal "« diagnostic.pdf » est une nouvelle version de « Diagnostic.pdf » dans la Bibliothèque.", flash[:notice]
  end

  test "refuses a file already in the project, or no file" do
    post project_documents_path(@project), params: { document: { file: pdf } }

    assert_no_difference -> { Document.count } do
      post project_documents_path(@project), params: { document: { file: pdf } }
    end
    assert_response :unprocessable_content
    assert_select ".tf-errors li", "Ce fichier est déjà dans la Bibliothèque."

    post project_documents_path(@project), params: { document: { tag: "diagnostic" } }
    assert_select ".tf-errors li", "Choisissez un fichier."
  end

  test "adds a note to the Library, which the search assistant can read" do
    get new_project_note_path(@project)
    assert_select "dialog h2", "Ajouter une note"

    post project_notes_path(@project), params: { document: { name: "Appel avec la banque", note: "Taux à 3,2 %" } }

    note = @project.documents.sole
    assert_equal ["Appel avec la banque", "note", "Taux à 3,2 %", "completed"],
                 [note.name, note.file_type, note.extracted_text, note.extraction_status]
    assert_not note.file.attached?
    assert_equal "La note « Appel avec la banque » a été ajoutée à la Bibliothèque.", flash[:notice]
  end

  test "keeps a note apart from a piece of the same name, and refuses a note without text" do
    @project.documents.create!(name: "Compromis.pdf", file_type: "pdf")

    post project_notes_path(@project), params: { document: { name: "Compromis", note: "Relu le 3 décembre" } }
    assert_nil @project.documents.find_by(file_type: "note").original

    assert_no_difference -> { Document.count } do
      post project_notes_path(@project), params: { document: { name: "Vide", note: " " } }
    end
    assert_select ".tf-errors li", "Écrivez le texte de la note."
  end

  test "returns 404 for a project of another user" do
    other = Project.create!(title: "Succession")

    get new_project_document_path(other)
    assert_response :not_found

    sign_in @user
    post project_notes_path(other), params: { document: { name: "Note", note: "Texte" } }
    assert_response :not_found
  end

  private

  def pdf
    fixture_file_upload("documents/diagnostic.pdf", "application/pdf")
  end
end
