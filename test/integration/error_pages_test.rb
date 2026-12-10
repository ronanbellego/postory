require "test_helper"

# Pages d'erreur de public/ (#106) : en français, au thème V5 (#223), autonomes.
class ErrorPagesTest < ActionDispatch::IntegrationTest
  PAGES = {
    "404" => "Cette page n'existe pas ou n'est plus accessible",
    "500" => "Une erreur est survenue de notre côté",
    "422" => "La demande n'a pas pu être traitée",
    "400" => "La demande est incomplète ou mal formée",
    "406-unsupported-browser" => "Votre navigateur n'est pas pris en charge"
  }.freeze

  # Comme en production (consider_all_requests_local = false) : Rails sert les pages de public/
  # au lieu de la page de débogage
  setup do
    @detailed = Rails.application.env_config["action_dispatch.show_detailed_exceptions"]
    Rails.application.env_config["action_dispatch.show_detailed_exceptions"] = false
  end

  teardown do
    Rails.application.env_config["action_dispatch.show_detailed_exceptions"] = @detailed
  end

  test "an unknown address shows the French 404 page" do
    get "/cette-page-n-existe-pas"

    assert_response :not_found
    assert_select "html[lang='fr']"
    assert_select "h1", PAGES["404"]
    assert_select "a[href='/']", "Retour à vos projets"
  end

  test "a project of another user shows the same 404 page, without revealing anything" do
    user = User.create!(email: "lea@example.com", password: "Password-123!", confirmed_at: Time.current)
    other = Project.create!(title: "Succession Martin")
    sign_in user

    get project_path(other)

    assert_response :not_found
    assert_select "h1", PAGES["404"]
    assert_no_match "Succession Martin", response.body
    assert_no_match "RecordNotFound", response.body
  end

  test "serves from public/ the illustration, the style, the fonts and the grain of the error pages" do
    css = Rails.public_path.join("error.css").read
    paths = ["/images/emilia-emmelee.webp", "/error.css"] + css.scan(%r{url\("(/[^"]+)"\)}).flatten
    assert_operator paths.size, :>=, 5

    paths.each do |path|
      get path
      assert_response :success, path
    end
  end

  test "each error page is in French, not indexed, and stands alone without the asset pipeline" do
    PAGES.each do |code, heading|
      html = Rails.public_path.join("#{code}.html").read
      page = Nokogiri::HTML5(html)

      assert_equal "fr", page.at("html")["lang"], code
      assert_equal "noindex, nofollow", page.at("meta[name='robots']")["content"], code
      assert_match(/ · Emailia\.me\z/, page.at("title").text, code)
      assert_equal "Emailia.me", page.at(".brand").text, code
      assert_no_match(/Postory/, page.at("body").text, code)
      assert_equal heading, page.at("h1").text, code
      assert_equal "Erreur #{code.to_i}", page.at(".code").text, code
      assert_match(/\AEmilia : « Oups, .+ »\z/, page.at(".says").text, code)
      assert page.at("a[href='/']"), code
      assert_equal "/images/emilia-emmelee.webp", page.at("img.art[alt]")["src"], code
      assert_empty page.css("script"), code
      # Seul style : public/error.css, statique (thème V5, #223)
      assert_match %r{\A/error\.css\?v=\d+\z}, page.at("link[rel='stylesheet']")["href"], code
      assert_equal 1, page.css("link[rel='stylesheet']").size, code
      assert_no_match(/assets\/|<%|exception|backtrace/i, html, code)
    end
  end
end
