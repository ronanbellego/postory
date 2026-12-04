module Ai
  class RequestBuilder
    def initialize(configuration)
      @configuration = configuration
    end

    def build(input:, instructions:, text_format:, max_output_tokens:, model:)
      @configuration.validate!(model: model)
      validate_input!(input)
      validate_instructions!(instructions)
      validate_text_format!(text_format)

      payload = base_payload(input, model)
      add_optional_fields(payload, instructions, text_format, max_output_tokens)
      payload
    end

    private

    def base_payload(input, model)
      {
        model: model,
        input: input,
        store: false
      }
    end

    def add_optional_fields(payload, instructions, text_format, max_output_tokens)
      payload[:instructions] = instructions if instructions.present?
      payload[:text] = { format: text_format } if text_format.present?
      add_token_limit(payload, max_output_tokens)
    end

    def add_token_limit(payload, value)
      return if value.nil?

      payload[:max_output_tokens] = validate_token_limit(value)
    end

    def validate_input!(input)
      valid_type = input.is_a?(String) || input.is_a?(Array)

      raise ArgumentError, "input must be a string or array" unless valid_type
      raise ArgumentError, "input cannot be empty" if input.blank?
    end

    def validate_instructions!(instructions)
      return if instructions.nil?
      return if instructions.is_a?(String) && instructions.present?

      raise ArgumentError, "instructions must be a non-empty string"
    end

    def validate_text_format!(text_format)
      return if text_format.nil?
      return if text_format.is_a?(Hash) && text_format.present?

      raise ArgumentError, "text_format must be a non-empty hash"
    end

    def validate_token_limit(value)
      limit = Integer(value)
      return limit if limit.positive?

      raise ArgumentError
    rescue ArgumentError, TypeError
      raise ArgumentError, "max_output_tokens must be a positive integer"
    end
  end
end
