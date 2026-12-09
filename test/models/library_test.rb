require "test_helper"

class LibraryTest < ActiveSupport::TestCase
  setup do
    @project = Project.create!(title: "Achat appartement")
    @compromis = @project.documents.create!(name: "Compromis de vente (projet).pdf", file_type: "pdf",
                                            tag: "contrat et acte", received_at: Time.zone.parse("2026-10-20"))
    @project.documents.create!(name: "Compromis signé.pdf", file_type: "pdf", tag: "contrat et acte",
                               received_at: Time.zone.parse("2026-11-20"), original: @compromis)
    @diagnostic = @project.documents.create!(name: "Dossier de diagnostics.pdf", file_type: "pdf",
                                             tag: "diagnostic", received_at: Time.zone.parse("2026-10-25"))
    @pret = @project.documents.create!(name: "Accord de principe de prêt.pdf", file_type: "pdf",
                                       tag: "offre de prêt", received_at: Time.zone.parse("2026-11-10"))
    @annonce = @project.documents.create!(name: "Annonce de l'appartement", file_type: "lien",
                                          tag: "plans et photos")
    Project.create!(title: "Succession").documents.create!(name: "Testament.pdf", file_type: "pdf", tag: "acte")
  end

  test "lists the pieces of the project only, newest first and undated last" do
    assert_equal [@pret, @diagnostic, @compromis, @annonce], Library.new(@project).documents.to_a
  end

  test "shows only the pieces with an accepted version, and only their accepted versions (#172)" do
    pending = @project.documents.create!(name: "Relevé.pdf", status: "pending")
    rejected = @project.documents.create!(name: "Publicité.pdf", status: "rejected")
    refused_version = @project.documents.create!(name: "Diagnostics corrigés.pdf", original: @diagnostic,
                                                 status: "rejected")
    late = @project.documents.create!(name: "Mandat.pdf", status: "rejected")
    accepted_version = @project.documents.create!(name: "Mandat signé.pdf", original: late)

    documents = Library.new(@project).documents

    assert_not_includes documents, pending
    assert_not_includes documents, rejected
    assert_includes documents, late # une version acceptée fait entrer la pièce
    assert_equal [accepted_version], late.history
    assert_equal [@diagnostic], @diagnostic.reload.history
    assert_not_includes @diagnostic.history, refused_version
  end

  test "searches by name without case" do
    assert_equal [@compromis], Library.new(@project, query: "  COMPROMIS ").documents.to_a
  end

  test "finds a piece by the name of one of its versions" do
    assert_equal [@compromis], Library.new(@project, query: "signé").documents.to_a
  end

  test "treats % and _ as plain characters" do
    assert_empty Library.new(@project, query: "%").documents
    assert_empty Library.new(@project, query: "_").documents
  end

  test "combines a file type, a tag and the search" do
    assert_equal [@diagnostic], Library.new(@project, file_type: "pdf", tag: "diagnostic").documents.to_a
    assert_equal [@pret], Library.new(@project, file_type: "pdf", query: "prêt").documents.to_a
    assert_empty Library.new(@project, file_type: "lien", tag: "diagnostic").documents
  end

  test "counts pieces by file type and by tag, versions and other projects aside" do
    library = Library.new(@project)

    assert_equal({ "pdf" => 3, "lien" => 1 }, library.counts("file_type"))
    assert_equal({ "contrat et acte" => 1, "diagnostic" => 1, "offre de prêt" => 1, "plans et photos" => 1 },
                 library.counts("tag"))
    assert_equal 4, library.total
  end

  test "counts each shortcut with the search and the filter of the other group" do
    library = Library.new(@project, tag: "plans et photos", file_type: "pdf")

    assert_equal({ "pdf" => 0, "lien" => 1 }, library.counts("file_type"))
    assert_equal({ "contrat et acte" => 1, "diagnostic" => 1, "offre de prêt" => 1, "plans et photos" => 0 },
                 library.counts("tag"))
    assert_equal({ "pdf" => 1, "lien" => 0 }, Library.new(@project, query: "dossier").counts("file_type"))
  end

  test "lists the values of a group, the most frequent first" do
    assert_equal %w[pdf lien], Library.new(@project).values("file_type")
  end

  test "shows the tag shortcuts on demand and falls back to file types otherwise" do
    assert_equal "tag", Library.new(@project, group: "tag").group
    assert_equal "file_type", Library.new(@project, group: "name").group
    assert_equal({}, Library.new(@project).counts("name"))
  end

  test "ignores blank filters" do
    library = Library.new(@project, query: " ", file_type: "", tag: nil)

    assert_not library.filtered?
    assert_equal 4, library.documents.size
  end
end
