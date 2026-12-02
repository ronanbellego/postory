# Annuaire du projet
class ContactsController < ApplicationController
  include ProjectScoped

  def index
    @directory = Directory.new(@project)
  end
end
