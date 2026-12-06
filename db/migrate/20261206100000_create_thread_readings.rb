# Lecture des conversations par l'agent (#148).
# - email_analyses.project_id : le projet qui a servi de contexte à l'analyse ; ses suggestions lui appartiennent,
#   même quand le mail est rattaché à plusieurs projets. Vide pour les analyses faites avant cette migration.
# - thread_readings : pour chaque projet, la dernière lecture de chaque fil de conversation. Un fil est « à lire »
#   s'il n'a pas de ligne, si un mail plus récent y est arrivé depuis (email_id n'est plus son dernier mail), ou si
#   l'analyse a échoué. L'état de la lecture est celui de l'analyse (queued, running, completed, failed).
class CreateThreadReadings < ActiveRecord::Migration[8.1]
  def change
    add_reference :email_analyses, :project, foreign_key: true

    create_table :thread_readings do |t|
      t.references :project, null: false, foreign_key: true, index: false
      t.string :thread_key, null: false
      t.references :email, null: false, foreign_key: true
      t.references :email_analysis, null: false, foreign_key: true

      t.timestamps
    end
    add_index :thread_readings, %i[project_id thread_key], unique: true
  end
end
