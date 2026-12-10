require "test_helper"

class MetaTagsHelperTest < ActionView::TestCase
  include ApplicationHelper

  test "falls back on config/meta.yml, with the application name" do
    assert_equal "Emailia.me — vos projets suivis depuis vos mails", meta_title
    assert_match(/\AEmailia\.me transforme les mails d'un projet/, meta_description)
  end

  test "prefers what the page sets" do
    content_for :title, "Timeline · Achat appartement · Emailia.me"
    content_for :meta_description, "Le projet de Léa."

    assert_equal "Timeline · Achat appartement · Emailia.me", meta_title
    assert_equal "Le projet de Léa.", meta_description
  end

  test "gives an absolute image address: the page's, or the default one (#218)" do
    assert_match %r{\Ahttp://test\.host/.*og-image.*\.png\z}, meta_image

    content_for :meta_image, "emilia-tricote.webp"
    assert_match %r{\Ahttp://test\.host/.*emilia-tricote.*\.webp\z}, meta_image
  end
end
