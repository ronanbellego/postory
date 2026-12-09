require "application_system_test_case"

# Mode sombre (#134) : l'application suit le réglage du système, par les variables de config/_theme.scss
class DarkModeTest < ApplicationSystemTestCase
  setup do
    @user = User.create!(email: "lea@example.com", password: "Password-123!", confirmed_at: Time.current)
    @project = Project.create!(title: "Achat appartement")
    @project.memberships.create!(user: @user, role: "owner")
    sign_in @user
  end

  test "follows the dark setting of the system" do
    visit project_events_path(@project)
    color_scheme "light"
    # Papier crème et encre presque noire (maquette V5)
    assert_equal "rgb(252, 249, 247)", style("body", "background-color")
    assert_equal "rgb(3, 3, 2)", style("body", "color")

    color_scheme "dark"

    # Papier brun-noir et encre crème
    assert_equal "rgb(20, 18, 16)", style("body", "background-color")
    assert_equal "rgb(246, 241, 234)", style("body", "color")
  end

  private

  # Réglage clair ou sombre simulé dans Chrome, quel que soit celui de la machine qui lance les tests
  def color_scheme(value)
    page.driver.browser.execute_cdp("Emulation.setEmulatedMedia",
                                    features: [{ name: "prefers-color-scheme", value: }])
  end

  def style(selector, property)
    page.evaluate_script("getComputedStyle(document.querySelector('#{selector}')).getPropertyValue('#{property}')")
  end
end
