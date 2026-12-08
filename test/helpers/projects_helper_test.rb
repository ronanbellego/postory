require "test_helper"

class ProjectsHelperTest < ActionView::TestCase
  test "un achat immobilier a le bandeau des maisons" do
    html = project_banner(Project.new(title: "Appartement", kind: "achat_immo"))

    assert_includes html, "ps-banner--house"
    assert_includes html, "bn-house"
  end

  test "un projet sans type a le bandeau du courrier" do
    html = project_banner(Project.new(title: "Succession"))

    assert_includes html, "ps-banner--mail"
    assert_includes html, "bn-envelope"
  end
end
