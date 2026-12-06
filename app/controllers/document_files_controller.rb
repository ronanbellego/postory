# Fichier d'une version d'une pièce : il s'ouvre dans un nouvel onglet, ou se télécharge avec ?download=1.
# Le fichier passe par Rails, qui vérifie à chaque fois que l'utilisateur est membre du projet : l'adresse
# du stockage (Cloudinary en production) n'est jamais montrée, et un lien copié ne sert à personne d'autre.
class DocumentFilesController < ApplicationController
  include ProjectScoped

  def show
    document = @project.documents.find(params[:document_id])
    blob = document.file.blob
    raise ActiveRecord::RecordNotFound unless blob

    send_data blob.download, filename: blob.filename.to_s, type: blob.content_type,
                             disposition: disposition_for(blob)
  end

  private

  # Le navigateur n'affiche que les types sans risque (PDF, images hors SVG, texte…) : tout autre fichier,
  # une page HTML jointe par exemple, est téléchargé et ne s'exécute jamais sur le domaine de l'application.
  def disposition_for(blob)
    inline = params[:download].blank? && ActiveStorage.content_types_allowed_inline.include?(blob.content_type)
    inline ? :inline : :attachment
  end
end
