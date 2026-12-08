# Assistant de recherche de la barre du bas (#173) : conversations privées de l'utilisateur, en JSON
class SearchConversationsController < ApplicationController
  rescue_from Ai::Errors::ConfigurationError, Ai::Errors::NetworkError, Ai::Errors::TemporaryApiError do
    render json: { error: "Le service IA est momentanément indisponible." }, status: :service_unavailable
  end
  rescue_from Ai::Errors::ApiError, Ai::Errors::ResponseError do |e|
    Rails.logger.error("Search assistant error: #{e.class}: #{e.message}")
    render json: { error: "La réponse de l'assistant n'a pas pu être produite." }, status: :bad_gateway
  end
  rescue_from ArgumentError do |e|
    render json: { error: e.message }, status: :unprocessable_entity
  end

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

  # Une question posée à l'assistant (#173) ; il répond pendant la requête, en 20 s au plus
  def ask
    conversation = current_user.search_conversations.find(params[:id])
    message = Ai::SearchAssistant.new(user: current_user, conversation:, query: params[:query]).call

    render json: { conversation_id: conversation.id, message: message_json(message) }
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
