# Bibliothèque du projet : recherche par nom et raccourcis par type de fichier ou par étiquette.
# Les filtres passent dans l'URL (?q=…&file_type=pdf&tag=…) : on peut la partager ou revenir en arrière.
class DocumentsController < ApplicationController
  include ProjectScoped

  def index
    @library = Library.new(@project, **library_params)
  end

  # Une pièce et ses versions, dans une fenêtre ouverte depuis une autre vue (fiche contact). L'aperçu
  # de la pièce viendra avec #27 et #62.
  def show
    @piece = @project.documents.pieces.includes(:email, versions: :email).find(params[:id])
  end

  private

  def library_params
    filters = params.permit(:q, :group, :file_type, :tag)
    { query: filters[:q], group: filters[:group], file_type: filters[:file_type], tag: filters[:tag] }
  end
end
