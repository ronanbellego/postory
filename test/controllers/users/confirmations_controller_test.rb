require "test_helper"

module Users
  class ConfirmationsControllerTest < ActionDispatch::IntegrationTest
    setup do
      @user = User.create!(
        email: "pauline@example.com",
        password: "Password-123!"
      )
    end

    test "displays the confirmation page without confirming the account" do
      token = confirmation_token_for(@user)

      get user_confirmation_path, params: { confirmation_token: token }

      assert_response :success
      assert_not @user.reload.confirmed?
    end

    test "rejects an invalid confirmation token" do
      get user_confirmation_path,
          params: { confirmation_token: "invalid-token" }

      assert_response :unprocessable_content
      assert_not @user.reload.confirmed?
    end

    test "redirects an already confirmed user to sign in" do
      @user.update!(confirmed_at: Time.current)
      token = confirmation_token_for(@user)

      get user_confirmation_path, params: { confirmation_token: token }

      assert_redirected_to new_user_session_path
      assert @user.reload.confirmed?
    end

    test "confirms the account only after an explicit POST" do
      token = confirmation_token_for(@user)

      assert_nil @user.reload.confirmed_at

      post confirm_user_email_path,
          params: { confirmation_token: token }

      assert_redirected_to new_user_session_path
      assert @user.reload.confirmed?
    end

    test "does not confirm an account with an invalid POST token" do
      post confirm_user_email_path,
           params: { confirmation_token: "invalid-token" }

      assert_response :unprocessable_content
      assert_not @user.reload.confirmed?
    end

    private

    def confirmation_token_for(user)
      raw_token, encrypted_token =
        Devise.token_generator.generate(User, :confirmation_token)

      user.update_columns(
        confirmation_token: encrypted_token,
        confirmation_sent_at: Time.current
      )

      raw_token
    end
  end
end
