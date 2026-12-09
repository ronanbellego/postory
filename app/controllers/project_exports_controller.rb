# « Exporter les données » (#187) : une fenêtre, ouverte depuis le bouton « + », qui propose de télécharger les
# mails du projet et ce que l'agent y a repéré, en CSV ou en JSON (RawEmailsController).
class ProjectExportsController < ApplicationController
  include ProjectScoped

  def new; end
end
