require "test_helper"

class DocumentsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = User.create!(email: "pauline@example.com", password: "Password-123!", confirmed_at: Time.current)
    @project = Project.create!(title: "Achat appartement")
    @project.memberships.create!(user: @user, role: "owner")
    @other_project = Project.create!(title: "Succession Martin")
  end

  test "updates the Bibliothèque live when mails are imported in the background (#258)" do
    sign_in @user

    get project_documents_path(@project)

    assert_select "turbo-cable-stream-source[signed-stream-name=?]",
                  Turbo::StreamsChannel.signed_stream_name([@project, :mails])
    assert_select "meta[name=turbo-refresh-method][content=morph]"
    assert_select "meta[name=turbo-refresh-scroll][content=preserve]"
  end

  test "redirects to sign in when logged out" do
    get project_documents_path(@project)

    assert_redirected_to new_user_session_path
  end

  test "lists the documents of the project" do
    @project.documents.create!(name: "Compromis de vente.pdf")
    sign_in @user
    get project_documents_path(@project)

    assert_response :success
    assert_select "nav[aria-label='Vues du projet'] a[aria-current='page']", "Bibliothèque"
    assert_select "h1", "Bibliothèque"
    assert_select ".lib-table .lib-name", "Compromis de vente.pdf"
  end

  test "says when the library is empty" do
    sign_in @user
    get project_documents_path(@project)

    assert_match "La Bibliothèque est vide", response.body
    assert_select ".lib-search", 0
    assert_select ".ps-views", 0
  end

  test "shows the title, the choice of view, the search, then the filters by file type and by tag" do
    create_pieces
    sign_in @user
    get project_documents_path(@project)

    assert_select ".ps-view-header h1", "Bibliothèque"
    assert_select ".ps-view-header .ps-views a.ps-view[aria-current='true']", "Tableau"
    assert_select ".ps-view-header .ps-views a.ps-view[href=?]", project_documents_path(@project, view: "cards"), "Cartes"
    assert_select "form.lib-search input[type=search][name=q]"
    assert_select ".ps-filter-group[aria-label='Type de fichier'] .lib-chip", 2
    assert_select ".ps-filter-group[aria-label='Type de fichier'] .lib-chip", text: /PDF\s+2/
    assert_select ".ps-filter-group[aria-label='Type de fichier'] .lib-chip", text: /Lien\s+1/
    assert_select ".ps-filter-group[aria-label='Étiquette'] .lib-chip", 3
    assert_select ".ps-filter-group[aria-label='Étiquette'] .lib-chip", text: /Offre de prêt\s+1/
    assert_select ".lib-count", text: /3 pièces sur 3/
    assert_select ".lib-table"
    assert_select ".lib-cards", 0
  end

  test "shows the pieces as cards, each opening the piece in a window" do
    create_pieces
    @project.documents.create!(name: "Compromis signé.pdf", file_type: "pdf", original: @compromis,
                               received_at: 1.hour.ago, email: create_email("Compromis signé", "Me Bernard"))
    sign_in @user
    get project_documents_path(@project), params: { view: "cards" }

    assert_select ".ps-views a.ps-view[aria-current='true']", "Cartes"
    assert_select ".lib-table", 0
    assert_select ".lib-card", 3
    assert_select ".lib-card a[href=?][data-turbo-frame='modal']", project_document_path(@project, @compromis) do
      assert_select ".lib-card-name", "Compromis de vente.pdf"
      assert_select ".lib-card-versions", "v2"
      assert_select ".lib-card-meta", text: /Me Bernard/
    end
    # Une teinte par étiquette, dans l'ordre des étiquettes de filtre
    assert_select ".lib-card-cover.ps-tone--0", 1
    # La même teinte sur l'étiquette de filtre, posée seule sur sa ligne
    assert_select ".ps-filter-group--line[aria-label='Étiquette'] a.lib-chip.ps-tone--0", text: /Contrat et acte/
    # Les filtres et la recherche gardent la vue
    assert_select "a.lib-chip[href=?]", project_documents_path(@project, view: "cards", file_type: ["lien"])
    assert_select "form.lib-search input[type=hidden][name=view][value=cards]"
  end

  test "filters with a tag, adds another of the same group and removes it with a second click" do
    create_pieces
    sign_in @user
    get project_documents_path(@project), params: { file_type: "lien" }

    assert_select ".lib-row", 1
    assert_select ".lib-row .lib-name", "Annonce de l'appartement"
    assert_select "a.lib-chip[aria-current='true'][href=?]", project_documents_path(@project, view: "table")
    assert_select "a.lib-chip:not([aria-current])[href=?]",
                  project_documents_path(@project, view: "table", file_type: %w[lien pdf])
  end

  test "shows the pieces of any of the chosen values of a group" do
    create_pieces
    sign_in @user
    get project_documents_path(@project), params: { file_type: %w[lien pdf] }

    assert_select ".lib-row", 3
    assert_select "a.lib-chip[aria-current='true']", 2
    assert_select "a.lib-chip[aria-current='true'][href=?]", project_documents_path(@project, view: "table", file_type: ["pdf"]),
                  text: /Lien/
  end

  test "combines the search with a file type and a tag" do
    create_pieces
    sign_in @user
    get project_documents_path(@project), params: { q: "prêt", file_type: "pdf", tag: "offre de prêt" }

    assert_select ".lib-row", 1
    assert_select ".lib-row .lib-name", "Offre de prêt.pdf"
    assert_select ".lib-count", text: /1 pièce sur 3/
  end

  test "counts each filter with the other filters" do
    create_pieces
    sign_in @user
    get project_documents_path(@project), params: { tag: "plans et photos" }

    assert_select ".lib-chip", text: /PDF\s+0/
    assert_select ".lib-chip", text: /Lien\s+1/
  end

  test "keeps the chosen filters and view in the search" do
    create_pieces
    sign_in @user
    get project_documents_path(@project), params: { q: "offre", file_type: "pdf", tag: "offre de prêt", view: "cards" }

    assert_select "form.lib-search input[type=search][name=q][value=offre]"
    assert_select "form.lib-search input[type=hidden][name='file_type[]'][value=pdf]"
    assert_select "form.lib-search input[type=hidden][name='tag[]'][value=?]", "offre de prêt"
    assert_select "form.lib-search input[type=hidden][name=view][value=cards]"
    assert_select "a.lib-chip[aria-current='true']", 2
  end

  test "clears all the filters in one click" do
    create_pieces
    sign_in @user
    get project_documents_path(@project), params: { q: "offre", tag: "offre de prêt" }

    assert_select "a.ps-clear[href=?]", project_documents_path(@project, view: "table")
  end

  test "says when nothing matches" do
    create_pieces
    sign_in @user
    get project_documents_path(@project), params: { q: "testament" }

    assert_select ".lib-row", 0
    assert_match "Aucune pièce ne correspond", response.body
  end

  test "lists a piece once and shows its current version" do
    create_pieces
    @project.documents.create!(name: "Compromis signé.pdf", file_type: "pdf", original: @compromis,
                               received_at: 1.hour.ago, email: create_email("Compromis signé", "Me Bernard"))
    sign_in @user

    get project_documents_path(@project)
    assert_select ".lib-row", 3
    assert_select ".lib-row", text: /2 versions/
    assert_select ".lib-row", text: /Me Bernard/
    assert_select ".lib-row", text: /Compromis signé/

    get project_documents_path(@project), params: { q: "signé" }
    assert_select ".lib-row .lib-name", "Compromis de vente.pdf"
  end

  test "unfolds the versions of a piece, the current one first" do
    create_pieces
    @project.documents.create!(name: "Compromis signé.pdf", file_type: "pdf", original: @compromis,
                               note: "Version signée", received_at: 1.hour.ago,
                               email: create_email("Compromis signé", "Me Bernard"))
    sign_in @user
    get project_documents_path(@project)

    assert_select "tbody.lib-piece[data-controller='library-versions']", 1
    assert_select "button.lib-toggle[aria-expanded='false']", 1
    assert_select "tr.lib-versions[hidden] .lib-version", 2
    assert_select "tr.lib-versions .lib-version:first-child", text: /v2\s+en vigueur.*Version signée.*Me Bernard/m
    assert_select "tr.lib-versions .lib-version:last-child", text: /v1/
    assert_select "tr.lib-versions .lib-version:last-child .lib-current", 0
  end

  test "groups two documents of the same name into one piece, the latest being current" do
    @project.documents.create!(name: "Diagnostics.pdf", file_type: "pdf", tag: "diagnostic",
                               received_at: 20.days.ago, email: create_email("Diagnostics", "Diag Habitat"))
    @project.documents.create!(name: "diagnostics.PDF", received_at: 2.days.ago,
                               email: create_email("Diagnostics mis à jour", "Diag Habitat Lyon"))
    sign_in @user
    get project_documents_path(@project)

    assert_select ".lib-row", 1
    assert_select ".lib-row .lib-name", "Diagnostics.pdf"
    assert_select ".lib-row", text: /v2\s+2 versions/
    assert_select ".lib-row", text: /Diag Habitat Lyon/
    assert_select ".lib-chip", text: /PDF\s+1/
    assert_select ".lib-count", text: /1 pièce sur 1/
    assert_select ".lib-version", 2
    assert_select ".lib-version:first-child", text: /v2\s+en vigueur.*Diagnostics mis à jour/m
    assert_select ".lib-version:last-child", text: /v1/
    assert_select ".lib-version:last-child .lib-current", 0
  end

  test "opens the source mail of a piece in a window" do
    create_pieces
    email = create_email("Compromis signé", "Me Bernard")
    @compromis.update!(email: email)
    sign_in @user
    get project_documents_path(@project)

    assert_select "a.lib-mail[data-turbo-frame='modal'][href=?]", project_email_path(@project, email),
                  text: "Compromis signé"
  end

  test "opens the current version in the side panel from its name and its row, each version from its line" do
    piece = @project.documents.create!(name: "Compromis de vente.pdf", file_type: "pdf", received_at: 3.days.ago)
    latest = @project.documents.create!(name: "Compromis signé.pdf", original: piece, received_at: 1.day.ago)
    [piece, latest].each { |document| attach_pdf(document) }
    sign_in @user
    get project_documents_path(@project)

    panel = project_document_path(@project, piece, version: latest.id)
    assert_select "tr.lib-row a.lib-name-link[href=?][data-turbo-frame='modal']", panel, text: "Compromis de vente.pdf"
    within_row = "tr.lib-row .lib-actions"
    assert_select "#{within_row} a", text: /Ouvrir/, count: 0 # le nom ouvre la pièce (#237)
    assert_select "#{within_row} a.lib-file-link[href=?]:not([target])",
                  project_document_file_path(@project, latest, download: 1), text: /Télécharger/
    assert_select "#{within_row} a[target=_blank]", 0
    assert_select ".lib-version:last-child a[href=?][data-turbo-frame='modal']",
                  project_document_path(@project, piece, version: piece.id)
    assert_select ".lib-version:last-child a[aria-label=?]", "Télécharger « Compromis de vente.pdf, v1 »"
    assert_select "tr.lib-versions td[colspan='9']"
  end

  test "opens a web link, a note or a piece without file in the panel, never a script link" do
    annonce = @project.documents.create!(name: "Annonce", file_type: "lien", url: "https://agence.example/annonce")
    piege = @project.documents.create!(name: "Piège", file_type: "lien", url: "javascript:alert(1)")
    note = @project.documents.create!(name: "Note du notaire", file_type: "note",
                                      extracted_text: "Rappeler le notaire.\n\nApporter le RIB.")
    sign_in @user
    get project_documents_path(@project)

    assert_select "tr.lib-row", text: /Annonce/ do
      assert_select "a.lib-name-link[data-turbo-frame='modal']", text: "Annonce"
      assert_select ".lib-actions a[href^='https']", 0
    end

    get project_document_path(@project, annonce), headers: { "Turbo-Frame" => "modal" }
    assert_select ".lib-preview--link", /Lien vers agence\.example/
    assert_select ".lib-preview a[href='https://agence.example/annonce'][target=_blank][rel='noopener noreferrer']",
                  text: /Ouvrir le lien/

    get project_document_path(@project, piege), headers: { "Turbo-Frame" => "modal" }
    assert_select ".lib-preview--none", /Aucun fichier/
    assert_select "a[href^='javascript']", 0

    get project_document_path(@project, note), headers: { "Turbo-Frame" => "modal" }
    assert_select ".lib-preview--note p", 2
    assert_select ".lib-preview--note", /Apporter le RIB/
    assert_select ".lib-preview-actions", 0
  end

  test "previews the chosen version in the side panel, and opens the others in the same panel" do
    piece = @project.documents.create!(name: "Projet d'acte.pdf", received_at: 3.days.ago)
    latest = @project.documents.create!(name: "Projet d'acte v2.pdf", original: piece, received_at: 1.day.ago)
    [piece, latest].each { |document| attach_pdf(document) }
    sign_in @user

    get project_document_path(@project, piece), headers: { "Turbo-Frame" => "modal" }
    assert_select "dialog.ps-side h2", "Projet d'acte v2.pdf" # la version en vigueur par défaut
    assert_select ".lib-preview--pdf iframe.lib-preview-frame[src=?][title=?]",
                  project_document_file_path(@project, latest), "Aperçu de « Projet d'acte v2.pdf, v2 »"
    assert_select ".lib-preview-actions a[href=?][target=_blank][data-turbo=false]",
                  project_document_file_path(@project, latest), text: /Nouvel onglet/
    assert_select ".lib-preview-actions a[href=?]", project_document_file_path(@project, latest, download: 1)
    assert_select ".dialog-list-item[aria-current='true']", text: /v2 · Projet d'acte v2\.pdf.*affichée/m
    assert_select ".dialog-list-item:last-child .dialog-list-actions a[href=?][data-turbo-frame='modal']",
                  project_document_path(@project, piece, version: piece.id)

    get project_document_path(@project, piece, version: piece.id), headers: { "Turbo-Frame" => "modal" }
    assert_select "dialog.ps-side h2", "Projet d'acte.pdf"
    assert_select ".lib-preview iframe[src=?]", project_document_file_path(@project, piece)
    assert_select ".mail-facts", /v1\s*\(remplacée\)/
  end

  test "previews an image, and offers only the download of a file the browser would not show safely" do
    photo = @project.documents.create!(name: "Salon.png")
    photo.file.attach(io: StringIO.new("\x89PNG\r\n\x1A\n".b), filename: "Salon.png", content_type: "image/png")
    page = @project.documents.create!(name: "Annonce.html")
    page.file.attach(io: StringIO.new("<html><script>alert(1)</script></html>"), filename: "Annonce.html",
                     content_type: "text/html")
    sign_in @user

    get project_document_path(@project, photo), headers: { "Turbo-Frame" => "modal" }
    assert_select ".lib-preview--image img[src=?][alt=?]", project_document_file_path(@project, photo),
                  "Aperçu de « Salon.png, v1 »"

    get project_document_path(@project, page), headers: { "Turbo-Frame" => "modal" }
    assert_select ".lib-preview--none", /Pas d'aperçu/
    assert_select "iframe", 0
    assert_select ".lib-preview-actions a[href=?]", project_document_file_path(@project, page, download: 1)
  end

  test "shows the current version when the version asked for belongs to another piece" do
    piece = @project.documents.create!(name: "Projet d'acte.pdf")
    other = @project.documents.create!(name: "Diagnostic.pdf")
    sign_in @user

    get project_document_path(@project, piece, version: other.id), headers: { "Turbo-Frame" => "modal" }
    assert_select "dialog.ps-side h2", "Projet d'acte.pdf"
  end

  test "returns 404 for a project of another user" do
    sign_in @user
    get project_documents_path(@other_project)

    assert_response :not_found
  end

  private

  def create_pieces
    @compromis = @project.documents.create!(name: "Compromis de vente.pdf", file_type: "pdf", tag: "contrat et acte",
                                            received_at: 2.days.ago)
    @project.documents.create!(name: "Offre de prêt.pdf", file_type: "pdf", tag: "offre de prêt",
                               received_at: 1.day.ago)
    @project.documents.create!(name: "Annonce de l'appartement", file_type: "lien", tag: "plans et photos")
  end

  def attach_pdf(document)
    document.file.attach(io: StringIO.new("%PDF-1.4"), filename: document.name, content_type: "application/pdf")
  end

  def create_email(subject, sender)
    @user.emails.create!(message_id: "<#{subject.parameterize}@example.com>", from_address: "notaire@etude.example",
                         from_name: sender, subject: subject)
  end

  test "shows a piece and its versions in a window, each version opening its source mail in the same window" do
    email = @user.emails.create!(message_id: "<acte@example.com>", from_address: "notaire@etude.example",
                                 from_name: "Me Bernard", subject: "Projet d'acte")
    piece = @project.documents.create!(name: "Projet d'acte.pdf", file_type: "pdf", tag: "contrat et acte",
                                       received_at: 3.days.ago)
    @project.documents.create!(name: "Projet d'acte v2.pdf", original: piece, email: email, note: "Prix corrigé",
                               received_at: 1.day.ago)
    sign_in @user

    get project_document_path(@project, piece), headers: { "Turbo-Frame" => "modal" }

    assert_response :success
    assert_select "turbo-frame#modal dialog.ps-side .ps-side-sheet h2", "Projet d'acte v2.pdf"
    assert_select ".mail-facts", text: /PDF.*Contrat et acte.*2/m
    assert_select ".dialog-list-main", 2
    assert_select ".dialog-list-item:first-child", text: /v2 · Projet d'acte v2\.pdf\s+en vigueur.*Me Bernard.*Prix corrigé/m
    assert_select ".dialog-list a[href=?]:not([data-turbo-frame])", project_email_path(@project, email), "Projet d'acte"
    assert_select "a[data-turbo-frame='_top'][href=?]", project_documents_path(@project, q: piece.name, anchor: "document_#{piece.id}"),
                  "Voir dans la Bibliothèque"
  end

  test "returns 404 for a piece of another project" do
    piece = @other_project.documents.create!(name: "Testament.pdf")
    sign_in @user

    get project_document_path(@project, piece)

    assert_response :not_found
  end

  test "offers to change the tag on the row, like in the Annuaire" do
    piece = @project.documents.create!(name: "Offre.pdf", tag: "offre de prêt")
    sign_in @user

    get project_documents_path(@project)

    assert_select "tr.lib-row[data-controller=inline-edit]" do
      assert_select "button[data-action='inline-edit#edit']", text: /Modifier/
      assert_select "input.lib-edit[name='document[tag]'][value=?][form=?]", "offre de prêt", "form_document_#{piece.id}"
      assert_select "form#form_document_#{piece.id}[action=?]", project_document_path(@project, piece) do
        assert_select "button", text: /Enregistrer/
        assert_select "button[data-action='inline-edit#cancel']", text: /Annuler/
      end
    end
    assert_select "datalist#document-tags option[value=?]", "diagnostic"
  end

  test "changes the tag of a piece and of its versions, then refreshes the Library" do
    piece = @project.documents.create!(name: "Offre.pdf", tag: "justificatif")
    version = @project.documents.create!(name: "Offre v2.pdf", original: piece)
    sign_in @user

    patch project_document_path(@project, piece), params: { document: { tag: "  Offre de prêt " } },
                                                  as: :turbo_stream

    assert_select "turbo-stream[action=refresh]"
    assert_equal "« Offre.pdf » est étiquetée « offre de prêt ».", flash[:notice]
    assert_equal ["offre de prêt", "offre de prêt"], [piece.reload.tag, version.reload.tag]
  end

  test "removes the tag of a piece when the field is emptied" do
    piece = @project.documents.create!(name: "Offre.pdf", tag: "justificatif")
    sign_in @user

    patch project_document_path(@project, piece), params: { document: { tag: "" } }

    assert_redirected_to project_documents_path(@project)
    assert_equal "L'étiquette de « Offre.pdf » a été retirée.", flash[:notice]
    assert_nil piece.reload.tag
  end

  test "does not change the tag of a piece of another project" do
    piece = @other_project.documents.create!(name: "Testament.pdf", tag: "justificatif")
    sign_in @user

    patch project_document_path(@project, piece), params: { document: { tag: "diagnostic" } }

    assert_response :not_found
    assert_equal "justificatif", piece.reload.tag
  end
end
