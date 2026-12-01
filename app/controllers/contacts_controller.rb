# Annuaire du projet
class ContactsController < ApplicationController
  include ProjectScoped

  def index
    @contacts = @project.contacts.order(:name)
  end
end
