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
end
