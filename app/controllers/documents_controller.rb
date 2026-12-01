# Bibliothèque du projet
class DocumentsController < ApplicationController
  include ProjectScoped

  def index
    # Les plus récentes d'abord. PostgreSQL range les dates nulles en tête d'un tri
    # décroissant : nulls_last les renvoie en fin de liste.
    @documents = @project.documents.order(Document.arel_table[:received_at].desc.nulls_last, created_at: :desc)
  end
end
