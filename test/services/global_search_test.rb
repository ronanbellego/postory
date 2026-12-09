require "test_helper"

class GlobalSearchTest < ActiveSupport::TestCase
  setup do
    @user = create_user("search@example.com")
    @other_user = create_user("other-search@example.com")

    @project = create_project(@user, "Projet accessible")
    @other_project = create_project(@other_user, "Projet privé")

    @email = create_email(
      @user,
      "Facture fournisseur",
      "Le règlement de la facture est prévu en janvier."
    )

    @document = @project.documents.create!(
      name: "contrat.pdf",
      extracted_text: "Le montant total du contrat est de 12500 euros."
    )

    @private_document = @other_project.documents.create!(
      name: "document-confidentiel.pdf",
      extracted_text: "Référence confidentielle AZERTY."
    )
  end

  test "finds emails by subject and body" do
    results = GlobalSearch.new(user: @user, query: "règlement").call

    assert_includes results.emails, @email
    assert_empty results.documents
  end

  test "finds documents by extracted content" do
    results = GlobalSearch.new(user: @user, query: "12500").call

    assert_includes results.documents, @document
    assert_empty results.emails
  end

  test "leaves out the pieces waiting for validation or refused (#172)" do
    pending = @project.documents.create!(name: "attente.pdf", extracted_text: "Montant 12500 en attente.",
                                         status: "pending")
    rejected = @project.documents.create!(name: "refus.pdf", extracted_text: "Montant 12500 refusé.",
                                          status: "rejected")

    documents = GlobalSearch.new(user: @user, query: "12500").call.documents

    assert_includes documents, @document
    assert_not_includes documents, pending
    assert_not_includes documents, rejected
  end

  test "searches without requiring accents" do
    accented_document = @project.documents.create!(
      name: "reunion.pdf",
      extracted_text: "La réunion de chantier est prévue lundi."
    )

    results = GlobalSearch.new(user: @user, query: "reunion").call

    assert_includes results.documents, accented_document
  end

  test "matches several terms and ranks the most relevant result first" do
    exact_match = @project.documents.create!(
      name: "facture-janvier.pdf",
      extracted_text: "Facture fournisseur reçue en janvier."
    )

    partial_match = @project.documents.create!(
      name: "facture.pdf",
      extracted_text: "Facture fournisseur reçue en décembre."
    )

    results = GlobalSearch.new(
      user: @user,
      query: "facture janvier"
    ).call

    assert_equal exact_match, results.documents.first
    assert_includes results.documents, partial_match
  end

  test "does not expose documents from projects the user cannot access" do
    results = GlobalSearch.new(user: @user, query: "AZERTY").call

    assert_empty results.documents
  end

  test "finds emails shared through an accessible project" do
    shared_email = create_email(
      @other_user,
      "Décision partagée",
      "La décision est validée."
    )

    @project.project_emails.create!(
      email: shared_email,
      source: "file"
    )

    results = GlobalSearch.new(user: @user, query: "Décision").call

    assert_includes results.emails, shared_email
  end

  test "does not find emails after their project sharing is removed" do
    shared_email = create_email(
      @other_user,
      "Décision confidentielle",
      "Cette décision ne doit plus être partagée."
    )

    project_email = @project.project_emails.create!(
      email: shared_email,
      source: "file"
    )

    project_email.update!(removed_at: Time.current)

    results = GlobalSearch.new(user: @user, query: "Décision").call

    assert_not_includes results.emails, shared_email
  end

  test "searches the useful words of a question, not its empty words (#173)" do
    signing = create_email(@user, "Rendez-vous de signature", "Le notaire propose de signer l'acte le 18 décembre.")
    chatter = create_email(@user, "Question", "Est-ce que tu peux me dire quelle heure il est ?")

    result = GlobalSearch.new(user: @user, query: "Est-ce que tu peux me dire quand le notaire doit signer ?").call

    assert_equal signing, result.emails.first
    assert_not_includes result.emails, chatter
  end

  test "returns no results for a blank query" do
    results = GlobalSearch.new(user: @user, query: "   ").call

    assert_empty results.emails
    assert_empty results.documents
  end

  test "escapes SQL wildcard characters in the query" do
    create_email(@user, "100% terminé", "Dossier terminé.")

    results = GlobalSearch.new(user: @user, query: "100%").call

    assert_equal ["100% terminé"], results.emails.map(&:subject)
  end

  private

  def create_user(email)
    User.create!(
      email: email,
      password: "Password-123!",
      confirmed_at: Time.current
    )
  end

  def create_project(user, title)
    project = Project.create!(title: title)
    project.memberships.create!(user: user, role: "owner")
    project
  end

  def create_email(user, subject, body)
    Email.create!(
      user: user,
      message_id: "<#{SecureRandom.uuid}@example.com>",
      from_address: "fournisseur@example.com",
      from_name: "Fournisseur",
      subject: subject,
      body_text: body
    )
  end
end
