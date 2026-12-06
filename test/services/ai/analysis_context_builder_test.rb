require "test_helper"
require "json"

module Ai
  class AnalysisContextBuilderTest < ActiveSupport::TestCase
    setup do
      @user = User.create!(
        email: "context@example.com",
        password: "Password-123!"
      )
    end

    test "includes only messages from the current thread" do
      root = create_email("<root@example.com>")
      current = create_email(
        "<reply@example.com>",
        in_reply_to: root.message_id
      )
      unrelated = create_email("<unrelated@example.com>")

      result = AnalysisContextBuilder.new(email: current).call

      payload = JSON.parse(result.dig(:input, 0, :content, 0, :text))

      assert_equal [root.id], result.dig(:snapshot, :thread_email_ids)
      assert_equal [root.id],
                   payload.fetch("previous_thread_messages").pluck("id")
      assert_not_includes payload.fetch("previous_thread_messages").pluck("id"),
                          unrelated.id
    end

    test "does not include unrelated emails when the current email has no parent" do
      current = create_email("<current@example.com>")
      unrelated = create_email("<unrelated@example.com>")

      result = AnalysisContextBuilder.new(email: current).call

      payload = JSON.parse(result.dig(:input, 0, :content, 0, :text))

      assert_empty result.dig(:snapshot, :thread_email_ids)
      assert_empty payload.fetch("previous_thread_messages")
      assert_not_includes payload.fetch("previous_thread_messages").pluck("id"),
                          unrelated.id
    end

    private

    def create_email(message_id, in_reply_to: nil)
      @user.emails.create!(
        message_id: message_id,
        in_reply_to: in_reply_to,
        from_address: "notaire@example.com"
      )
    end
  end
end
