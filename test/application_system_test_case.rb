require "test_helper"

# Capybara 3.40 vide le navigateur entre deux tests avec Storage.clearDataForOrigin(origin: "*"),
# que Chrome refuse depuis ses versions récentes (« * is not a valid URL »). Dans ce seul cas,
# on efface les cookies avec Network.clearBrowserCookies. À retirer quand Capybara sera corrigé.
module ChromeStorageResetFix
  private

  def execute_cdp(cmd, params = {})
    super
  rescue Selenium::WebDriver::Error::InvalidArgumentError
    raise unless cmd == "Storage.clearDataForOrigin" && params[:origin] == "*"

    super("Network.clearBrowserCookies")
  end
end
Capybara::Selenium::Driver::ChromeDriver.prepend(ChromeStorageResetFix)

class ApplicationSystemTestCase < ActionDispatch::SystemTestCase
  driven_by :selenium, using: :headless_chrome, screen_size: [1400, 1000]

  include Devise::Test::IntegrationHelpers

  # Sur la CI, les polices de l'application arrivent parfois après l'affichage : le texte, d'abord dans la police de
  # secours, change de largeur et les boutons se décalent ; un clic ou une mesure faits entre-temps tombent à côté.
  # Chaque visite attend donc que les polices soient chargées.
  def visit(...)
    super.tap { wait_for_fonts }
  end

  def wait_for_fonts
    page.evaluate_async_script("document.fonts.ready.then(() => arguments[0](true))")
  end
end
