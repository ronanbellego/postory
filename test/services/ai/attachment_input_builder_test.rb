require "test_helper"

module Ai
  class AttachmentInputBuilderTest < ActiveSupport::TestCase
    class FakePartBuilder
      attr_reader :remaining_bytes, :documents

      def initialize(results)
        @results = results
        @remaining_bytes = []
        @documents = []
      end

      def call(document, remaining_bytes:)
        @documents << document
        @remaining_bytes << remaining_bytes
        @results.fetch(@documents.length - 1)
      end
    end

    setup do
      @project = Project.create!(title: "Achat appartement")
      @user = User.create!(
        email: "attachments@example.com",
        password: "Password-123!"
      )
      @email = @user.emails.create!(
        message_id: "<mail@example.com>",
        from_address: "notaire@example.com"
      )
      @documents = [
        @project.documents.create!(name: "compromis.pdf", email: @email),
        @project.documents.create!(name: "diagnostic.pdf", email: @email)
      ]
    end

    test "builds parts and manifests for each email document" do
      builder = AttachmentInputBuilder.new(email: @email)
      prepared = [
        {
          part: { type: "input_file", filename: "compromis.pdf" },
          bytes: 100,
          manifest: { document_id: @documents.first.id }
        },
        {
          part: { type: "input_file", filename: "diagnostic.pdf" },
          bytes: 200,
          manifest: { document_id: @documents.last.id }
        }
      ]
      part_builder = FakePartBuilder.new(prepared)

      builder.instance_variable_set(:@part_builder, part_builder)

      result = builder.call

      assert_equal prepared.map { |item| item[:part] }, result[:parts]
      assert_equal prepared.map { |item| item[:manifest] }, result[:included]
      assert_empty result[:omitted]
      assert_equal [34 * 1024 * 1024, (34 * 1024 * 1024) - 100],
                   part_builder.remaining_bytes
      assert_equal @documents, part_builder.documents
    end

    test "returns empty collections when the email has no documents" do
      email = @user.emails.create!(
        message_id: "<empty@example.com>",
        from_address: "notaire@example.com"
      )

      result = AttachmentInputBuilder.new(email: email).call

      assert_equal({ parts: [], included: [], omitted: [] }, result)
    end
  end
end
