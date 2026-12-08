module Ai
  class Configuration
    attr_reader :api_key, :model, :open_timeout, :read_timeout, :write_timeout

    def initialize(
      api_key: ENV.fetch("OPENAI_API_KEY", nil),
      model: ENV.fetch("OPENAI_MODEL", nil),
      open_timeout: ENV.fetch("OPENAI_OPEN_TIMEOUT", "5"),
      read_timeout: ENV.fetch("OPENAI_READ_TIMEOUT", "20"),
      write_timeout: ENV.fetch("OPENAI_WRITE_TIMEOUT", "30")
    )
      @api_key = api_key.to_s.strip
      @model = model.to_s.strip
      @open_timeout = parse_timeout(open_timeout, "open_timeout")
      @read_timeout = parse_timeout(read_timeout, "read_timeout")
      @write_timeout = parse_timeout(write_timeout, "write_timeout")
    end

    def validate!(model: @model)
      raise Ai::Errors::ConfigurationError, "OPENAI_API_KEY is missing" if api_key.blank?
      raise Ai::Errors::ConfigurationError, "OPENAI_MODEL is missing" if model.to_s.blank?

      self
    end

    private

    def parse_timeout(value, name)
      timeout = Float(value)
      return timeout if timeout.finite? && timeout.positive?

      raise Ai::Errors::ConfigurationError, "#{name} must be a positive number"
    rescue ArgumentError, TypeError
      raise Ai::Errors::ConfigurationError, "#{name} must be a positive number"
    end
  end
end
