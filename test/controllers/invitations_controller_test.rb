require "test_helper"
require "digest"
require "securerandom"

class InvitationsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @owner = create_user("owner@example.com")
    @member = create_user("member@example.com")
    @outsider = create_user("outsider@example.com")

    @project = Project.create!(title: "Achat appartement")
    @project.memberships.create!(user: @owner, role: "owner")
    @project.memberships.create!(user: @member, role: "member")
  end

  test "redirects visitors to sign in when creating an invitation" do
    assert_no_difference "Invitation.count" do
      post project_invitations_path(@project),
           params: { invitation: { email: "invitee@example.com" } }
    end

    assert_redirected_to new_user_session_path
  end

  test "forbids a regular member from inviting someone" do
    sign_in @member

    assert_no_difference "Invitation.count" do
      post project_invitations_path(@project),
           params: { invitation: { email: "invitee@example.com" } }
    end

    assert_response :forbidden
  end

  test "returns not found when a non-member accesses another user's project" do
    sign_in @outsider

    post project_invitations_path(@project),
         params: { invitation: { email: "invitee@example.com" } }

    assert_response :not_found
  end

  test "allows the project owner to send an invitation" do
    sign_in @owner

    assert_difference "Invitation.count", 1 do
      post project_invitations_path(@project),
           params: { invitation: { email: "  Invitee@Example.com " } }
    end

    assert_redirected_to root_path
    assert_equal "Invitation envoyée à invitee@example.com.", flash[:notice]

    invitation = Invitation.find_by!(email: "invitee@example.com")
    assert_equal @owner, invitation.invited_by
  end

  test "opens the invitation window over the home page for the owner" do
    sign_in @owner

    get new_project_invitation_path(@project)

    assert_response :success
    assert_select ".home-projects" # l'accueil, sous la fenêtre
    assert_select "turbo-frame#modal dialog.ps-dialog" do
      assert_select "h2", "Inviter un membre"
      assert_select "form[action=?][method=post][data-turbo-frame='_top']", project_invitations_path(@project) do
        assert_select "input[type=email][name='invitation[email]'][required]"
      end
    end
  end

  test "keeps the invitation window to the owner of the project" do
    sign_in @member
    get new_project_invitation_path(@project)
    assert_response :forbidden

    sign_out @member
    sign_in @outsider
    get new_project_invitation_path(@project)
    assert_response :not_found
  end

  test "comes back to the home page when the address is invalid or already a member" do
    sign_in @owner

    post project_invitations_path(@project), params: { invitation: { email: "pas-une-adresse" } }
    assert_redirected_to root_path
    assert_equal "Adresse email invalide.", flash[:alert]

    post project_invitations_path(@project), params: { invitation: { email: @member.email } }
    assert_redirected_to root_path
    assert_equal "Cette personne est déjà membre du projet.", flash[:alert]
  end

  test "allows a visitor to view a valid invitation" do
    _invitation, token = create_invitation

    get invitation_path(token)

    assert_response :success
  end

  test "forbids a different signed-in user from viewing an invitation" do
    _invitation, token = create_invitation

    sign_in @outsider
    get invitation_path(token)

    assert_response :forbidden
  end

  test "requires authentication to accept an invitation" do
    _invitation, token = create_invitation

    post accept_invitation_path(token)

    assert_redirected_to new_user_session_path
  end

  test "rejects acceptance by a different signed-in user" do
    invitation, token = create_invitation

    sign_in @outsider
    post accept_invitation_path(token)

    assert_response :not_found
    assert_not invitation.reload.accepted?
  end

 test "redirects an unconfirmed invited user to sign in" do
  invitee = create_user("invitee@example.com", confirmed: false)
  invitation, token = create_invitation(email: invitee.email)

  sign_in invitee
  post accept_invitation_path(token)

  assert_redirected_to new_user_session_path
  assert_not invitation.reload.accepted?
end

  test "allows the confirmed invited user to accept the invitation" do
    invitee = create_user("invitee@example.com")
    invitation, token = create_invitation(email: invitee.email)

    sign_in invitee

    assert_difference -> { @project.memberships.count }, 1 do
      post accept_invitation_path(token)
    end

    assert_redirected_to project_path(@project)
    assert_equal "member", @project.memberships.find_by!(user: invitee).role
    assert invitation.reload.accepted?
    assert_equal invitee, invitation.accepted_by
  end

  test "rejects an expired invitation" do
    _invitation, token = create_invitation(expires_at: 1.minute.ago)

    get invitation_path(token)

    assert_response :not_found
  end

  private

  def create_user(email, confirmed: true)
    User.create!(
      email: email,
      password: "Password-123!",
      confirmed_at: confirmed ? Time.current : nil
    )
  end

  def create_invitation(email: "invitee@example.com", expires_at: 7.days.from_now)
    token = SecureRandom.urlsafe_base64(32)

    invitation = @project.invitations.create!(
      email: email,
      invited_by: @owner,
      token_digest: Digest::SHA256.hexdigest(token),
      expires_at: expires_at
    )

    [invitation, token]
  end
end
