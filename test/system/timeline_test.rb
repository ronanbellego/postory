require "application_system_test_case"

class TimelineTest < ApplicationSystemTestCase
  setup do
    @user = User.create!(email: "lea@example.com", password: "Password-123!", confirmed_at: Time.current)
    @project = Project.create!(title: "Achat appartement")
    @project.memberships.create!(user: @user, role: "owner")

    email = @user.emails.create!(message_id: "<offre@example.com>", from_address: "agence@lilas.example",
                                 from_name: "Julien Morel", subject: "Votre offre est acceptée",
                                 body_text: "Le vendeur accepte votre offre.", sent_at: 20.days.ago)
    ProjectEmail.create!(project: @project, email: email)
    @project.events.create!(kind: "event", title: "Signature du compromis", starts_on: 10.days.ago,
                            phase: "Offre et compromis")
    @project.events.create!(kind: "task", title: "Envoyer les bulletins de salaire", ends_on: 5.days.from_now,
                            status: "open", phase: "Financement")
    sign_in @user
  end

  test "hides and shows a family" do
    visit project_events_path(@project)
    assert_text "3 éléments affichés"

    click_button "Mails"

    assert_no_text "Votre offre est acceptée"
    assert_text "2 éléments affichés sur 3"
    assert_selector "button[aria-pressed='false']", text: "Mails"

    click_button "Mails"

    assert_text "Votre offre est acceptée"
    assert_text "3 éléments affichés"
  end

  test "hides a phase, mails having none" do
    visit project_events_path(@project)

    click_button "Financement"
    assert_no_text "Envoyer les bulletins de salaire"
    assert_text "Signature du compromis"

    click_button "Sans phase"
    assert_no_text "Votre offre est acceptée"
    assert_text "1 éléments affichés sur 3"
  end

  test "offers to show everything again when nothing matches" do
    visit project_events_path(@project)

    click_button "Mails"
    click_button "Événements"
    click_button "Tâches"
    assert_text "Aucun élément ne correspond aux filtres."

    click_button "Tout afficher"

    assert_text "3 éléments affichés"
    assert_no_text "Aucun élément ne correspond aux filtres."
  end

  test "reverses the order, the today marker moving along" do
    visit project_events_path(@project)
    assert_equal ["Votre offre est acceptée", "Signature du compromis", "Aujourd'hui", "Envoyer les bulletins de salaire"],
                 timeline_rows

    click_button "Plus ancien en haut"

    assert_button "Plus récent en haut"
    assert_equal ["Envoyer les bulletins de salaire", "Aujourd'hui", "Signature du compromis", "Votre offre est acceptée"],
                 timeline_rows
  end

  test "unfolds the details of an element" do
    visit project_events_path(@project)
    assert_no_text "Le vendeur accepte votre offre."

    find(".tl-item--mail summary").click

    assert_text "Le vendeur accepte votre offre."
    assert_text "agence@lilas.example"
  end

  private

  def timeline_rows
    all(".tl-list > li").map { |row| row[:class].include?("tl-today") ? "Aujourd'hui" : row.find(".tl-title").text }
  end
end
