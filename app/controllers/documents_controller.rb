# Bibliothèque du projet : recherche par nom et raccourcis par type de fichier ou par étiquette.
# Les filtres passent dans l'URL (?q=…&file_types[]=pdf&tags[]=…) : on peut la partager ou revenir en arrière.
class DocumentsController < ApplicationController
  include ProjectScoped

  def index
    @library = Library.new(@project, **library_params)
  end

  private

  def library_params
    filters = params.permit(:q, :group, file_types: [], tags: [])
    { query: filters[:q], group: filters[:group], file_types: filters[:file_types], tags: filters[:tags] }
  end
end
