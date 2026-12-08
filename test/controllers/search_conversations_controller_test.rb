require "test_helper"

class SearchConversationsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = User.create!(
      email: "search-controller@example.com",
      password: "Password-123!",
      confirmed_at: Time.current
    )

    @other_user = User.create!(
      email: "other-search-controller@example.com",
      password: "Password-123!",
      confirmed_at: Time.current
    )

    @conversation = @user.search_conversations.create!
    sign_in @user
  end

  test "lists only the current user's conversations" do
    @other_user.search_conversations.create!(title: "Conversation privée")

    get search_conversations_path, as: :json

    assert_response :success
    conversations = JSON.parse(response.body)

    assert_equal 1, conversations.size
    assert_equal @conversation.id, conversations.first.fetch("id")
  end

  test "creates a conversation" do
    assert_difference("SearchConversation.count", 1) do
      post search_conversations_path, as: :json
    end

    assert_response :created
    result = JSON.parse(response.body)

    assert result.fetch("id").present?
    assert_equal "Nouvelle conversation", result.fetch("title")
  end

  test "shows the conversation and its messages" do
    @conversation.search_messages.create!(
      role: "user",
      content: "Quelle est la prochaine échéance ?"
    )

    get search_conversation_path(@conversation), as: :json

    assert_response :success
    result = JSON.parse(response.body)

    assert_equal @conversation.id, result.fetch("id")
    assert_equal 1, result.fetch("messages").size
    assert_equal "user", result.fetch("messages").first.fetch("role")
  end

  test "does not show another user's conversation" do
    private_conversation = @other_user.search_conversations.create!

    get search_conversation_path(private_conversation), as: :json

    assert_response :not_found
  end

  test "asks a question and returns the assistant message" do
    conversation = @conversation

    fake_service = Object.new
    fake_service.define_singleton_method(:call) do
      conversation.search_messages.create!(
        role: "assistant",
        content: "La réponse est le 15 janvier.",
        sources: [
          {
            "source_id" => "document:12",
            "type" => "document",
            "record_id" => 12,
            "project_id" => 4,
            "title" => "facture.pdf"
          }
        ]
      )
    end

    with_search_assistant(->(_arguments) { fake_service }) do
      post ask_search_conversation_path(@conversation),
           params: { query: "Quelle est l'échéance ?" },
           as: :json
    end

    assert_response :success
    result = JSON.parse(response.body)
    message = result.fetch("message")

    assert_equal @conversation.id, result.fetch("conversation_id")
    assert_equal "assistant", message.fetch("role")
    assert_includes message.fetch("content"), "15 janvier"
    assert_equal "document:12", message.fetch("sources").first.fetch("source_id")
  end

  test "returns unprocessable entity for an empty question" do
    post ask_search_conversation_path(@conversation),
         params: { query: " " },
         as: :json

    assert_response :unprocessable_entity
    assert_equal "Question vide", JSON.parse(response.body).fetch("error")
  end

  test "does not allow asking questions in another user's conversation" do
    private_conversation = @other_user.search_conversations.create!

    post ask_search_conversation_path(private_conversation),
         params: { query: "Question privée" },
         as: :json

    assert_response :not_found
  end

  private

  def with_search_assistant(factory)
    singleton = Ai::SearchAssistant.singleton_class
    singleton.alias_method :new_without_test_override, :new
    singleton.define_method(:new) do |**arguments|
      factory.call(arguments)
    end

    yield
  ensure
    if singleton&.method_defined?(:new_without_test_override)
      singleton.alias_method :new, :new_without_test_override
      singleton.remove_method :new_without_test_override
    end
  end
end
