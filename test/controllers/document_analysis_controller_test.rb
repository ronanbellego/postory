require "test_helper"

class DocumentAnalysisControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = User.create!(
      email: "document-analysis@example.com",
      password: "Password-123!",
      confirmed_at: Time.current
    )

    @project = Project.create!(title: "Projet documentaire")
    @project.memberships.create!(user: @user, role: "owner")

    @piece = @project.documents.create!(name: "Compromis.pdf")
    attach_pdf(@piece)

    sign_in @user
  end

  test "queues text extraction and creates an analysis when requested" do
    assert_difference("DocumentAnalysis.count", 1) do
      assert_enqueued_with(job: ExtractDocumentTextJob, args: [@piece.id]) do
        post analyze_project_document_path(@project, @piece)
      end
    end

    assert_redirected_to project_document_path(@project, @piece)
    assert_equal "queued", @piece.document_analyses.sole.status
  end

  test "queues analysis directly when text extraction is already completed" do
    @piece.update!(
      extraction_status: "completed",
      extracted_text: "Contenu du compromis de vente."
    )

    assert_difference("DocumentAnalysis.count", 1) do
      assert_enqueued_with(job: AnalyzeDocumentJob) do
        post analyze_project_document_path(@project, @piece)
      end
    end

    assert_redirected_to project_document_path(@project, @piece)
    assert_equal "queued", @piece.document_analyses.sole.status
  end

  test "does not enqueue extraction again when it is already processing" do
    @piece.update!(extraction_status: "processing")

    assert_difference("DocumentAnalysis.count", 1) do
      assert_no_enqueued_jobs(only: ExtractDocumentTextJob) do
        post analyze_project_document_path(@project, @piece)
      end
    end

    assert_redirected_to project_document_path(@project, @piece)
    assert_equal "queued", @piece.document_analyses.sole.status
  end

  test "rejects a piece belonging to another project" do
    other_project = Project.create!(title: "Autre projet")
    other_piece = other_project.documents.create!(name: "Autre.pdf")
    attach_pdf(other_piece)

    post analyze_project_document_path(@project, other_piece)

    assert_response :not_found
    assert_equal 0, DocumentAnalysis.count
  end

  test "rejects a piece without an attached file" do
    piece = @project.documents.create!(name: "Sans fichier.pdf")

    post analyze_project_document_path(@project, piece)

    assert_redirected_to project_document_path(@project, piece)
    assert_equal 0, DocumentAnalysis.count
  end

  private

  def attach_pdf(document)
    document.file.attach(
      io: StringIO.new("%PDF-1.4"),
      filename: document.name,
      content_type: "application/pdf"
    )
  end
end
