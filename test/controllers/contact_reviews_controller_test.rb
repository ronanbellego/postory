require "test_helper"

class ContactReviewsControllerTest < ActionDispatch::IntegrationTest
  include ReadingTestHelper

  setup do
    @project = reading_project
    @user = @project.memberships.first.user
    thread_mail(@project, "<1@n.fr>", sent_at: 1.day.ago)
    @contact = @project.contacts.find_by!(address: "claire@notaire.fr")
    sign_in @user
  end

  test "adds a pending contact to the Directory and marks it as reviewed (#172)" do
    travel_to Time.zone.local(2026, 12, 9, 10) do
      patch project_contact_review_path(@project, @contact), params: { status: "accepted" }
    end

    assert_redirected_to project_path(@project)
    assert_equal "« claire@notaire.fr » a été ajouté à l'Annuaire.", flash[:notice]
    assert_equal ["accepted", Time.zone.local(2026, 12, 9, 10)], [@contact.reload.status, @contact.reviewed_at]
  end

  test "refuses a contact, who does not come back with the next mail (#172)" do
    patch project_contact_review_path(@project, @contact), params: { status: "rejected" }
    assert_equal "« claire@notaire.fr » a été refusé.", flash[:notice]

    thread_mail(@project, "<2@n.fr>", sent_at: 1.hour.ago)

    assert_equal ["rejected"], @project.contacts.where(address: "claire@notaire.fr").pluck(:status)
  end

  test "refuses any other decision" do
    patch project_contact_review_path(@project, @contact), params: { status: "maybe" }

    assert_response :unprocessable_content
  end

  test "returns 404 for the contact of another user's project" do
    other = reading_project(User.create!(email: "max@example.com", password: "Password-123!"))
    contact = other.contacts.create!(address: "x@n.fr", status: "pending")

    patch project_contact_review_path(@project, contact), params: { status: "accepted" }

    assert_response :not_found
  end
end
