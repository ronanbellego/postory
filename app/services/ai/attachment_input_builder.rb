module Ai
  class AttachmentInputBuilder
    MAX_TOTAL_BYTES = 34 * 1024 * 1024

    def initialize(email:, documents: nil, omitted_reason: nil)
      @email = email
      @documents = documents
      @omitted_reason = omitted_reason
      @part_builder = AttachmentPartBuilder.new
    end

    def call
      selected_documents = documents
      return omitted_documents(selected_documents) if @omitted_reason

      build_attachments(selected_documents)
    end

    private

    def documents
      (@documents || @email.documents)
        .includes(file_attachment: :blob)
        .to_a
    end

    def omitted_documents(selected_documents)
      {
        parts: [],
        included: [],
        omitted: selected_documents.map do |document|
          {
            document_id: document.id,
            reason: @omitted_reason
          }
        end
      }
    end

    def build_attachments(selected_documents)
      result = { parts: [], included: [], omitted: [], bytes: 0 }

      selected_documents.each do |document|
        append_attachment(result, document)
      end

      result.except(:bytes)
    end

    def append_attachment(result, document)
      prepared = @part_builder.call(
        document,
        remaining_bytes: MAX_TOTAL_BYTES - result[:bytes]
      )

      result[:bytes] += prepared[:bytes]
      result[:parts] << prepared[:part] if prepared[:part]
      result[:included] << prepared[:manifest] if prepared[:manifest]
      result[:omitted] << prepared[:omitted] if prepared[:omitted]
    end
  end
end
