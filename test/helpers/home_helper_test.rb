require "test_helper"

class HomeHelperTest < ActionView::TestCase
  include ProjectsHelper
  setup do
    @user = User.new(email: "lea@example.com", first_name: "Léa")
  end

  test "greets by the moment of the day, with a message of the day of the week" do
    monday_morning = Time.zone.local(2026, 12, 7, 9)
    greeting = home_greeting(@user, monday_morning)
    assert_equal "Bonjour Léa", greeting.title
    assert_equal "Une nouvelle semaine commence : voici où en sont vos projets.", greeting.message

    friday_afternoon = Time.zone.local(2026, 12, 11, 15)
    assert_equal ["Bon après-midi Léa", "Dernière ligne droite avant le week-end."],
                 home_greeting(@user, friday_afternoon).to_a
  end

  test "falls back on the moment of the day, and keeps the evening message every day" do
    tuesday_morning = Time.zone.local(2026, 12, 8, 8)
    assert_equal "Un café, et on fait le point sur vos projets ?", home_greeting(@user, tuesday_morning).message

    monday_night = Time.zone.local(2026, 12, 7, 23)
    assert_equal ["Bonsoir Léa", "Un dernier coup d'œil avant de fermer la journée ?"],
                 home_greeting(@user, monday_night).to_a
  end

  test "greets by address a user without first name" do
    @user.first_name = nil

    assert_equal "Bonjour lea@example.com", home_greeting(@user, Time.zone.local(2026, 12, 8, 8)).title
  end
end
