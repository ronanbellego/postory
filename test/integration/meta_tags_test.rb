require "test_helper"

# Balises meta et aperçus de lien (#216)
class MetaTagsTest < ActionDispatch::IntegrationTest
  test "describes the sign in page for search engines and link previews" do
    get new_user_session_path

    description = "Emailia.me transforme les mails d'un projet, achat immobilier ou succession, en tableau de bord " \
                  "partagé tenu à jour par un agent IA : dates, pièces, contacts."
    title = "Se connecter · Emailia.me" # titre de la page (#217) ; le titre par défaut est testé dans le helper
    assert_select "title", title
    assert_select "meta[name='description'][content=?]", description
    assert_select "meta[property='og:site_name'][content='Emailia.me']"
    assert_select "meta[property='og:title'][content=?]", title
    assert_select "meta[property='og:description'][content=?]", description
    assert_select "meta[property='og:type'][content='website']"
    assert_select "meta[property='og:url'][content=?]", "http://www.example.com#{new_user_session_path}"
    assert_select "meta[property='og:locale'][content='fr_FR']"
    assert_select "meta[name='twitter:title'][content=?]", title
    assert_select "meta[name='twitter:description'][content=?]", description
  end

  test "shows the 1200 × 630 image in link previews (#218)" do
    get new_user_session_path

    image = css_select("meta[property='og:image']").first&.[]("content")
    assert_match %r{\Ahttp://www\.example\.com/assets/og-image-\h+\.png\z}, image
    assert_select "meta[property='og:image:width'][content='1200']"
    assert_select "meta[property='og:image:height'][content='630']"
    assert_select "meta[name='twitter:card'][content='summary_large_image']"
    assert_select "meta[name='twitter:image'][content=?]", image
  end

  test "takes the title and the description set by the page" do
    user = User.create!(email: "lea@example.com", password: "Password-123!", confirmed_at: Time.current)
    sign_in user

    get projects_path

    assert_select "meta[property='og:title'][content=?]", "Accueil · Mes projets · Emailia.me"
    assert_select "meta[name='twitter:title'][content=?]", "Accueil · Mes projets · Emailia.me"
  end
end
