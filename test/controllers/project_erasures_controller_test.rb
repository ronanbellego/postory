require "test_helper"

class ProjectErasuresControllerTest < ActionDispatch::IntegrationTest
  include ActiveJob::TestHelper
  include ReadingTestHelper

  setup do
    @project = reading_project
    @user = @project.memberships.first.user
    thread_mail(@project, "<1@n.fr>", sent_at: 1.day.ago)
    sign_in @user
  end

  test "is offered from the window that renames the project" do
    get edit_project_path(@project), headers: { "Turbo-Frame" => "modal" }

    assert_select "a[href=?]", new_project_erasure_path(@project), "Supprimer le projet…"
  end

  test "says what will be erased and asks for the name of the project" do
    get new_project_erasure_path(@project), headers: { "Turbo-Frame" => "modal" }

    assert_response :success
    assert_select "dialog[aria-labelledby=erase-project-title]" do
      assert_select ".erase-list li", text: "1 mail, avec ce que l'agent y a lu ;"
      assert_select "input[name=title]"
      assert_select "input[type=submit][value='Supprimer le projet']"
    end
  end

  test "removes every access at once, then erases the project in the background" do
    assert_enqueued_with(job: EraseProjectJob, args: [@project]) do
      post project_erasure_path(@project), params: { title: " Achat  appartement " }
    end

    assert_redirected_to root_path
    assert_equal "Le projet « Achat appartement » est en cours de suppression.", flash[:notice]
    assert_empty @user.projects.reload

    perform_enqueued_jobs
    assert_not Project.exists?(@project.id)
  end

  test "keeps the project when the name does not match" do
    assert_no_enqueued_jobs do
      post project_erasure_path(@project), params: { title: "Achat" }
    end

    assert_response :unprocessable_content
    assert_select ".tf-errors", /Écrivez exactement le nom du projet/
    assert_equal [@project], @user.projects.to_a
  end

  test "is reserved to the owner, and to the projects of the user" do
    member = User.create!(email: "marc@example.com", password: "Password-123!", confirmed_at: Time.current)
    @project.memberships.create!(user: member, role: "member")
    sign_in member

    post project_erasure_path(@project), params: { title: "Achat appartement" }
    assert_response :forbidden

    stranger = User.create!(email: "max@example.com", password: "Password-123!", confirmed_at: Time.current)
    sign_in stranger
    post project_erasure_path(@project), params: { title: "Achat appartement" }
    assert_response :not_found
    assert Project.exists?(@project.id)
  end
end
