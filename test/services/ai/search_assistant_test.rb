require "test_helper"

module Ai
  class SearchAssistantTest < ActiveSupport::TestCase
    class FakeClient
      attr_reader :arguments

      def initialize(response: nil)
        @response = response
      end

      def create_response(**arguments)
        @arguments = arguments
        return @response.call(arguments) if @response.respond_to?(:call)

        @response
      end

      def output_text(response)
        response
      end

      def model
        "fake-search-model"
      end
    end

    setup do
      @user = create_user("assistant@example.com")
      @other_user = create_user("other-assistant@example.com")

      @project = create_project(@user, "Projet assistant")

      @email = Email.create!(
        user: @user,
        message_id: "<assistant-test@example.com>",
        from_address: "fournisseur@example.com",
        from_name: "Fournisseur",
        subject: "Échéance de règlement",
        body_text: "Le règlement de la facture est attendu le 15 janvier."
      )

      @project.project_emails.create!(
        email: @email,
        source: "file"
      )

      @document = @project.documents.create!(
        name: "facture.pdf",
        extracted_text: "[PAGE 1]\nÉchéance de paiement : 15 janvier."
      )

      @conversation = @user.search_conversations.create!
    end

    test "generates an answer using accessible emails and documents" do
      client = FakeClient.new(
        response: lambda do |arguments|
          context = JSON.parse(arguments.fetch(:input))
          citations = context.fetch("sources").map { |source| source.fetch("source_id") }

          JSON.generate(
            "answer" => "L'échéance identifiée est le 15 janvier.",
            "citations" => citations
          )
        end
      )

      message = SearchAssistant.new(
        user: @user,
        conversation: @conversation,
        query: "échéance",
        client: client
      ).call

      context = JSON.parse(client.arguments.fetch(:input))
      sources = context.fetch("sources")

      assert_equal "échéance", context.fetch("question")
      assert_equal 2, sources.size
      assert_equal ["email", "document"], sources.map { |source| source.fetch("type") }
      assert_equal "assistant", message.role
      assert_includes message.content, "15 janvier"
      assert_equal 2, message.sources.size
      assert_equal "fake-search-model", client.model
      assert_includes client.arguments.fetch(:instructions), "N'invente aucun fait"
    end

    test "uses previous questions to understand and search a follow-up question" do
      previous_document = @project.documents.create!(
        name: "devis-travaux.pdf",
        extracted_text: "[PAGE 1]\nDevis reçu pour un montant de 8 500 euros."
      )

      @conversation.search_messages.create!(
        role: "user",
        content: "Quels sont les montants des devis reçus ?"
      )

      @conversation.search_messages.create!(
        role: "assistant",
        content: "J'ai identifié un devis de 8 500 euros.",
        sources: [
          {
            "source_id" => "document:#{previous_document.id}",
            "type" => "document",
            "record_id" => previous_document.id,
            "project_id" => @project.id,
            "title" => previous_document.name
          }
        ]
      )

      client = FakeClient.new(
        response: lambda do |arguments|
          context = JSON.parse(arguments.fetch(:input))
          citations = context.fetch("sources").map { |source| source.fetch("source_id") }

          JSON.generate(
            "answer" => "Le devis identifié précédemment est de 8 500 euros.",
            "citations" => citations
          )
        end
      )

      message = SearchAssistant.new(
        user: @user,
        conversation: @conversation,
        query: "Et lesquels ont été facturés ?",
        client: client
      ).call

      context = JSON.parse(client.arguments.fetch(:input))
      history = context.fetch("conversation_history")
      source_ids = context.fetch("sources").map { |source| source.fetch("source_id") }

      assert_equal 2, history.size
      assert_equal "user", history.first.fetch("role")
      assert_includes history.first.fetch("content"), "devis reçus"
      assert_includes history.last.fetch("content"), "8 500 euros"
      assert_includes source_ids, "document:#{previous_document.id}"
      assert_equal "assistant", message.role
      assert_equal ["document:#{previous_document.id}"], message.sources.map { |source| source.fetch("source_id") }
    end

    test "stores the user's question and the assistant answer" do
      client = valid_client

      SearchAssistant.new(
        user: @user,
        conversation: @conversation,
        query: "échéance",
        client: client
      ).call

      messages = @conversation.search_messages.order(:created_at, :id)

      assert_equal %w[user assistant], messages.map(&:role)
      assert_equal "échéance", messages.first.content
      assert_equal "Réponse de test.", messages.last.content
    end

    test "does not call the AI client when no source matches" do
      client = FakeClient.new(response: nil)

      message = SearchAssistant.new(
        user: @user,
        conversation: @conversation,
        query: "élément totalement absent",
        client: client
      ).call

      assert_nil client.arguments
      assert_includes message.content, "Je n'ai trouvé aucun email"
      assert_empty message.sources
    end

    test "rejects an empty question" do
      client = FakeClient.new(response: nil)

      assert_raises(ArgumentError) do
        SearchAssistant.new(
          user: @user,
          conversation: @conversation,
          query: " ",
          client: client
        ).call
      end

      assert_nil client.arguments
      assert_empty @conversation.search_messages
    end

    test "rejects a conversation belonging to another user" do
      other_conversation = @other_user.search_conversations.create!
      client = FakeClient.new(response: nil)

      assert_raises(ArgumentError) do
        SearchAssistant.new(
          user: @user,
          conversation: other_conversation,
          query: "échéance",
          client: client
        ).call
      end

      assert_nil client.arguments
      assert_empty other_conversation.search_messages
    end

    test "rejects invalid JSON returned by the AI client" do
      client = FakeClient.new(response: "réponse invalide")

      assert_raises(Ai::Errors::ResponseError) do
        SearchAssistant.new(
          user: @user,
          conversation: @conversation,
          query: "échéance",
          client: client
        ).call
      end
    end

    test "rejects citations referencing unknown sources" do
      client = FakeClient.new(
        response: JSON.generate(
          "answer" => "Réponse non vérifiable.",
          "citations" => ["document:999999"]
        )
      )

      assert_raises(Ai::Errors::ResponseError) do
        SearchAssistant.new(
          user: @user,
          conversation: @conversation,
          query: "échéance",
          client: client
        ).call
      end
    end

    test "limits the conversation title to the first question" do
      long_question = "échéance " * 20

      SearchAssistant.new(
        user: @user,
        conversation: @conversation,
        query: long_question,
        client: valid_client
      ).call

      assert_equal 80, @conversation.reload.title.length
    end

    test "sends the passage of a long document that holds the answer, not its beginning (#173)" do
      filler = "Clause générale sans rapport avec la question posée par l'acquéreur. " * 300
      @project.documents.create!(
        name: "compromis-long.pdf",
        extracted_text: "[PAGE 1]\nCompromis de vente. Le montant du prix est fixé ci-après.\n#{filler}" \
                        "[PAGE 9]\nDépôt de garantie : l'acquéreur versera un dépôt de garantie de 23 800 euros.\n#{filler}"
      )
      client = FakeClient.new(response: JSON.generate("answer" => "23 800 euros.", "citations" => []))

      SearchAssistant.new(user: @user, conversation: @conversation, client:,
                          query: "Quel est le montant du dépôt de garantie à verser ?").call

      source = JSON.parse(client.arguments.fetch(:input)).fetch("sources")
                   .find { |candidate| candidate.fetch("title") == "compromis-long.pdf" }
      assert_includes source.fetch("excerpt"), "dépôt de garantie de 23 800 euros"
      assert_operator source.fetch("excerpt").length, :<=, SearchAssistant::MAX_SOURCE_CHARS
    end

    test "searches a follow-up question with the words of the previous one, not with its empty words (#173)" do
      @conversation.search_messages.create!(role: "user", content: "Quels devis de travaux avons-nous reçus ?")
      @conversation.search_messages.create!(role: "assistant", content: "Un devis de plomberie.")
      assistant = SearchAssistant.new(user: @user, conversation: @conversation, query: "Et lesquels ?",
                                      client: FakeClient.new)

      queries = assistant.send(:search_queries, assistant.send(:conversation_history))

      assert_equal ["Quels devis de travaux avons-nous reçus ?", "devis", "travaux", "reçus"], queries
      assert_equal %w[devis travaux reçus], assistant.send(:excerpt_terms, assistant.send(:conversation_history))
    end

    test "keeps the useful words and at most fifteen searches per question (#173)" do
      query = "Est-ce que tu peux me dire quand le notaire, la banque, le courtier, l'agence, le syndic, le géomètre, " \
              "l'huissier, l'assureur, le vendeur, le maire, le clerc, le voisin et le gardien signent l'acte ?"
      assistant = SearchAssistant.new(user: @user, conversation: @conversation, query:, client: FakeClient.new)

      queries = assistant.send(:search_queries, [])

      assert_equal SearchAssistant::MAX_SEARCH_QUERIES, queries.size
      assert_equal query, queries.first
      assert_operator query.length, :<=, 200
      assert_equal %w[notaire banque courtier agence syndic], queries[1, 5]
      assert_empty queries & %w[est ce que tu peux me dire quand le la et]
    end

    test "links a cited version of a piece to its first version, the page that opens it (#173)" do
      first = @project.documents.create!(name: "bail.pdf", extracted_text: "Bail, version 1 : loyer de 700 euros.")
      second = @project.documents.create!(name: "bail.pdf", original: first,
                                          extracted_text: "Bail, version 2 : loyer de 720 euros.")
      client = FakeClient.new(response: lambda do |arguments|
        ids = JSON.parse(arguments.fetch(:input)).fetch("sources").map { |source| source.fetch("source_id") }
        JSON.generate("answer" => "720 euros.", "citations" => ids & ["document:#{second.id}"])
      end)

      message = SearchAssistant.new(user: @user, conversation: @conversation, query: "loyer du bail", client:).call

      cited = message.sources.sole
      assert_equal "document:#{second.id}", cited.fetch("source_id")
      assert_equal first.id, cited.fetch("record_id")
    end

    test "answers within 20 seconds by default, while the analyses keep 60 seconds (#173)" do
      client = SearchAssistant.new(user: @user, conversation: @conversation, query: "x").instance_variable_get(:@client)

      assert_in_delta 20.0, client.instance_variable_get(:@configuration).read_timeout
      assert_in_delta 60.0, Configuration.new.read_timeout
    end

    private

    def valid_client
      FakeClient.new(
        response: lambda do |arguments|
          context = JSON.parse(arguments.fetch(:input))
          citations = context.fetch("sources").map { |source| source.fetch("source_id") }

          JSON.generate(
            "answer" => "Réponse de test.",
            "citations" => citations
          )
        end
      )
    end

    def create_user(email)
      User.create!(
        email: email,
        password: "Password-123!",
        confirmed_at: Time.current
      )
    end

    def create_project(user, title)
      project = Project.create!(title: title)
      project.memberships.create!(user: user, role: "owner")
      project
    end
  end
end
