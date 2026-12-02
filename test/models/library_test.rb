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

  test "combines values of a group with OR, and groups and search with AND" do
    filters = { file_types: %w[pdf lien], tags: ["diagnostic", "plans et photos"] }

    assert_equal [@diagnostic, @annonce], Library.new(@project, **filters).documents.to_a
    assert_equal [@annonce], Library.new(@project, **filters, query: "annonce").documents.to_a
  end

  test "counts pieces by file type and by tag, versions and other projects aside" do
    library = Library.new(@project)

    assert_equal({ "pdf" => 3, "lien" => 1 }, library.counts("file_type"))
    assert_equal({ "contrat et acte" => 1, "diagnostic" => 1, "offre de prêt" => 1, "plans et photos" => 1 },
                 library.counts("tag"))
    assert_equal 4, library.total
  end

  test "keeps the shortcut counts whatever the filters" do
    library = Library.new(@project, file_types: ["lien"], query: "annonce")

    assert_equal({ "pdf" => 3, "lien" => 1 }, library.shortcuts)
  end

  test "shows the tag shortcuts on demand and falls back to file types otherwise" do
    assert_equal "tag", Library.new(@project, group: "tag").group
    assert_equal "file_type", Library.new(@project, group: "name").group
    assert_equal({}, Library.new(@project).counts("name"))
  end

  test "ignores blank filters" do
    library = Library.new(@project, query: " ", file_types: [""], tags: nil)

    assert_not library.filtered?
    assert_equal 4, library.documents.size
  end
end
