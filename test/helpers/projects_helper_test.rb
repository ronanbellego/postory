require "test_helper"

class ProjectsHelperTest < ActionView::TestCase
  test "un achat immobilier a le halo bleu et violet" do
    html = project_banner(Project.new(title: "Appartement", kind: "achat_immo"))

    assert_includes html, "ps-halo ps-halo--sky"
    assert_includes html, "ps-halo-orb"
    assert_includes html, 'aria-hidden="true"'
  end

  test "un projet sans type a le halo rose et orangé" do
    html = project_banner(Project.new(title: "Succession"))

    assert_includes html, "ps-halo ps-halo--dawn"
  end
end
