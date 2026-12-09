# Ajouter une note à la Bibliothèque (#187), dans une fenêtre ouverte depuis le bouton « + ». Une note est une
# pièce sans fichier (file_type « note ») : son titre est son nom, son texte sa note. Le texte sert aussi de
# texte extrait, pour que l'assistant de recherche la trouve.
class NotesController < ApplicationController
  include ProjectScoped

  def new
    @note = @project.documents.new(file_type: "note")
  end

  def create
    @note = @project.documents.new(note_attributes)
    if complete?(@note) && @note.save
      flash[:notice] = "La note « #{@note.name} » a été ajoutée à la Bibliothèque."
      refresh_view(project_documents_path(@project))
    else
      render :new, status: :unprocessable_content
    end
  end

  private

  def complete?(note)
    note.errors.add(:base, "Donnez un titre à la note.") if note.name.blank?
    note.errors.add(:base, "Écrivez le texte de la note.") if note.note.blank?
    note.errors.none?
  end

  def note_attributes
    note = params.expect(document: %i[name note tag])
    text = note[:note].to_s.strip
    { name: note[:name].to_s.strip, note: text, tag: note[:tag].to_s.strip.downcase.presence, file_type: "note",
      received_at: Time.current, extracted_text: text, extraction_status: "completed", extracted_at: Time.current }
  end
end
