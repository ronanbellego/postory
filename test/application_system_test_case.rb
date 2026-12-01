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
end
