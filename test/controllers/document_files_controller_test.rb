require "test_helper"

class DocumentFilesControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = User.create!(email: "pauline@example.com", password: "Password-123!", confirmed_at: Time.current)
    @project = Project.create!(title: "Achat appartement")
    @project.memberships.create!(user: @user, role: "owner")
    @compromis = @project.documents.create!(name: "Compromis de vente.pdf", file_type: "pdf")
    attach(@compromis, "%PDF-1.4 compromis", "Compromis de vente.pdf", "application/pdf")
  end

  test "redirects to sign in when logged out" do
    get project_document_file_path(@project, @compromis)

    assert_redirected_to new_user_session_path
  end

  test "opens a PDF in the browser" do
    sign_in @user
    get project_document_file_path(@project, @compromis)

    assert_response :success
    assert_equal "application/pdf", response.media_type
    assert_match(/\Ainline; filename="Compromis de vente.pdf"/, response.headers["Content-Disposition"])
    assert_equal "%PDF-1.4 compromis", response.body
  end

  test "downloads the file on demand" do
    sign_in @user
    get project_document_file_path(@project, @compromis, download: 1)

    assert_response :success
    assert_match(/\Aattachment; filename="Compromis de vente.pdf"/, response.headers["Content-Disposition"])
  end

  test "always downloads a file the browser could run, such as a web page" do
    page = @project.documents.create!(name: "Page.html")
    attach(page, "<script>alert(1)</script>", "page.html", "text/html")
    svg = @project.documents.create!(name: "Plan.svg")
    attach(svg, '<svg xmlns="http://www.w3.org/2000/svg"><script>alert(1)</script></svg>', "plan.svg", "image/svg+xml")
    sign_in @user

    [page, svg].each do |document|
      get project_document_file_path(@project, document)

      assert_response :success
      assert_match(/\Aattachment;/, response.headers["Content-Disposition"])
    end
  end

  test "downloads a web page disguised as a PDF, its type being read from its content" do
    fake = @project.documents.create!(name: "Faux.pdf")
    attach(fake, "<!DOCTYPE html><html><body><script>alert(1)</script></body></html>", "faux.pdf",
           "application/pdf")
    sign_in @user
    get project_document_file_path(@project, fake)

    assert_match(/\Aattachment;/, response.headers["Content-Disposition"])
  end

  test "opens an older version of a piece" do
    older = @project.documents.create!(name: "Compromis de vente.pdf", original: @compromis, checksum: "older")
    attach(older, "%PDF-1.4 ancien", "Compromis de vente.pdf", "application/pdf")
    sign_in @user
    get project_document_file_path(@project, older)

    assert_response :success
    assert_equal "%PDF-1.4 ancien", response.body
  end

  test "returns 404 for a piece without a file" do
    link = @project.documents.create!(name: "Annonce", file_type: "lien", url: "https://agence.example/annonce")
    sign_in @user
    get project_document_file_path(@project, link)

    assert_response :not_found
  end

  test "returns 404 for a piece of another project of the user" do
    other_project = Project.create!(title: "Succession Martin")
    other_project.memberships.create!(user: @user, role: "owner")
    sign_in @user
    get project_document_file_path(other_project, @compromis)

    assert_response :not_found
  end

  test "returns 404 for a project of another user" do
    stranger = User.create!(email: "intrus@example.com", password: "Password-123!", confirmed_at: Time.current)
    sign_in stranger
    get project_document_file_path(@project, @compromis)

    assert_response :not_found
  end

  private

  def attach(document, content, filename, content_type)
    document.file.attach(io: StringIO.new(content), filename: filename, content_type: content_type)
  end
end
