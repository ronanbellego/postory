module Ai
  class ResponseParser
    def self.parse(response)
      raise_api_error(response) unless successful?(response)

      parsed = JSON.parse(response.body.to_s)
      raise Ai::Errors::ResponseError, "Invalid OpenAI response structure" unless parsed.is_a?(Hash)

      parsed
    rescue JSON::ParserError
      raise Ai::Errors::ResponseError, "OpenAI returned invalid JSON"
    end

    def self.output_text(response)
      validate_structure!(response)

      texts = response["output"].flat_map do |item|
        message_texts(item)
      end

      texts.join("\n").presence
    end

    def self.validate_structure!(response)
      return if response.is_a?(Hash) && response["output"].is_a?(Array)

      raise Ai::Errors::ResponseError, "Invalid OpenAI response structure"
    end

    def self.successful?(response)
      (200..299).cover?(response.code.to_i)
    end

    def self.message_texts(item)
      return [] unless item.is_a?(Hash) && item["type"] == "message"

      Array(item["content"]).filter_map do |part|
        part["text"] if output_text_part?(part)
      end
    end

    def self.output_text_part?(part)
      part.is_a?(Hash) &&
        part["type"] == "output_text" &&
        part["text"].is_a?(String)
    end

    def self.raise_api_error(response)
      details = error_details(response.body)
      status = response.code.to_i

      error_class = status == 429 || status >= 500 ? Ai::Errors::TemporaryApiError : Ai::Errors::ApiError
      raise error_class.new(
        status: status,
        message: details["message"].presence || "OpenAI API returned HTTP #{status}",
        provider_code: details["code"]
      )
    end

    def self.error_details(body)
      parsed = JSON.parse(body.to_s)
      return {} unless parsed.is_a?(Hash)

      error = parsed["error"]
      error.is_a?(Hash) ? error : {}
    rescue JSON::ParserError
      {}
    end

    private_class_method :successful?, :message_texts,
                         :output_text_part?, :raise_api_error, :error_details
  end
end
