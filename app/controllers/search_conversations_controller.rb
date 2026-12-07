class SearchConversationsController < ApplicationController
  def index
    conversations = current_user.search_conversations.latest_first.limit(50)

    render json: conversations.as_json(only: %i[id title created_at updated_at])
  end

  def show
    conversation = current_user.search_conversations.find(params[:id])

    render json: {
      id: conversation.id,
      title: conversation.title,
      messages: conversation.search_messages.order(:created_at, :id).map do |message|
        message_json(message)
      end
    }
  end

  def create
    conversation = current_user.search_conversations.create!

    render json: {
      id: conversation.id,
      title: conversation.title
    }, status: :created
  end

  def ask
    conversation = current_user.search_conversations.find(params[:id])

    message = Ai::SearchAssistant.new(
      user: current_user,
      conversation: conversation,
      query: params[:query]
    ).call

    render json: {
      conversation_id: conversation.id,
      message: message_json(message)
    }
  rescue Ai::Errors::ConfigurationError, Ai::Errors::NetworkError,
         Ai::Errors::TemporaryApiError => error
    render json: { error: "Le service IA est momentanément indisponible." },
           status: :service_unavailable
  rescue Ai::Errors::ApiError, Ai::Errors::ResponseError => error
    Rails.logger.error("Search assistant error: #{error.class}: #{error.message}")
    render json: { error: "La réponse de l'assistant n'a pas pu être produite." },
           status: :bad_gateway
  rescue ArgumentError => error
    render json: { error: error.message }, status: :unprocessable_entity
  end

  private

  def message_json(message)
    {
      id: message.id,
      role: message.role,
      content: message.content,
      sources: message.sources,
      created_at: message.created_at
    }
  end
end
