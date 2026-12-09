require "test_helper"

class ProjectsHelperTest < ActionView::TestCase
  test "chaque vue a la palette de son halo" do
    { "events" => "green", "documents" => "orange", "contacts" => "blue", "raw_emails" => "purple" }.each do |name, palette|
      define_singleton_method(:controller_name) { name }
      html = project_banner

      assert_includes html, "ps-halo ps-halo--#{palette}"
      assert_includes html, "ps-halo-orb"
      assert_includes html, 'aria-hidden="true"'
    end
  end

  test "gives the same tone to the same rank in every view, starting again after the last one" do
    assert_equal "ps-tone ps-tone--0", project_tone(0)
    assert_equal "ps-tone ps-tone--0", project_tone(ProjectsHelper::TONES.size)
    assert_equal({ "Financement" => "ps-tone ps-tone--0", "Signature" => "ps-tone ps-tone--1" },
                 project_tones(%w[Financement Signature]))
  end
end
