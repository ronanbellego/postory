# Bibliothèque du projet : recherche par nom et raccourcis par type de fichier ou par étiquette.
# Les filtres passent dans l'URL (?q=…&file_type=pdf&tag=…) : on peut la partager ou revenir en arrière.
class DocumentsController < ApplicationController
  include ProjectScoped

  def index
    @library = Library.new(@project, **library_params)
  end

  private

  def library_params
    filters = params.permit(:q, :group, :file_type, :tag)
    { query: filters[:q], group: filters[:group], file_type: filters[:file_type], tag: filters[:tag] }
  end
end
