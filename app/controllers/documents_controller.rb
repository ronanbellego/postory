# Bibliothèque du projet : recherche par nom et raccourcis par type de fichier ou par étiquette.
# Les filtres passent dans l’URL (?q=…&file_type=pdf&tag=…) : on peut la partager ou revenir en arrière.

class DocumentsController < ApplicationController
  include ProjectScoped

  def index
    @library = Library.new(@project, **library_params)
  end

  # Une pièce et ses versions, dans le panneau latéral (#193), ouvert depuis la Bibliothèque ou une autre vue :
  # l'aperçu de la version demandée (?version=, la version en vigueur par défaut), ses métadonnées, puis les
  # autres versions, chacune s'ouvrant dans le même panneau.
  def show
    @piece = @project.documents.pieces
                     .includes(:email, file_attachment: :blob, versions: [:email, { file_attachment: :blob }])
                     .find(params[:id])
    @history = @piece.history
    @version = @history.find { |version| version.id.to_s == params[:version].to_s } || @history.last
  end

  # Ajouter une pièce, dans une fenêtre ouverte depuis le bouton « + »
  def new
    @document = @project.documents.new
  end

  def create
    @document = DocumentUploader.new(@project, **upload_params).call
    if @document.persisted?
      added = @document.original ? "est une nouvelle version de « #{@document.original.name} »" : "a été ajoutée"
      flash[:notice] = "« #{@document.name} » #{added} dans la Bibliothèque."
      refresh_view(project_documents_path(@project))
    else
      render :new, status: :unprocessable_content
    end
  end

  # Changer l'étiquette d'une pièce, depuis son panneau : la Bibliothèque se met à jour sur place
  def update
    piece = @project.documents.pieces.find(params[:id])
    if piece.retag(params.expect(document: [:tag])[:tag])
      flash[:notice] = if piece.tag then "« #{piece.name} » est étiquetée « #{piece.tag} »."
                       else "L'étiquette de « #{piece.name} » a été retirée."
                       end
    else
      flash[:alert] = "L'étiquette de « #{piece.name} » n'a pas pu être changée."
    end
    refresh_view(project_documents_path(@project))
  end

  # « Analyser cette pièce » : la version en vigueur, par l'agent (#173)
  def analyze
    @piece = @project.documents.pieces.find(params[:id])
    flash_type, message = DocumentAnalysisRequester.new(@piece, requested_by: current_user).call

    redirect_to project_document_path(@project, @piece), flash_type => message
  end

  private

  def upload_params
    upload = params.expect(document: %i[file tag note])
    { file: upload[:file], tag: upload[:tag], note: upload[:note] }
  end

  def library_params
    filters = params.permit(:q, :view, :file_type, :tag, file_type: [], tag: [])
    { query: filters[:q], view: filters[:view], file_type: filters[:file_type], tag: filters[:tag] }
  end
end
