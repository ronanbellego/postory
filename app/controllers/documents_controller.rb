# Bibliothèque du projet
class DocumentsController < ApplicationController
  include ProjectScoped

  def index
    @documents = @project.documents.order(received_at: :desc)
  end
end
