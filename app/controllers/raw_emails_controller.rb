# Données brutes d'un projet (#19) : ses mails tels qu'Emailia.me les a lus, filtrés (?filter=pieces…), et leur
# export en CSV ou en JSON (/raw_emails.csv, /raw_emails.json) avec le même filtre.
class RawEmailsController < ApplicationController
  include ProjectScoped

  def index
    @raw_data = RawData.new(@project, filter: params[:filter])
    @owner = current_user.memberships.exists?(project: @project, role: "owner")

    respond_to do |format|
      format.html
      format.csv { send_export(:csv, "text/csv; charset=utf-8") }
      format.json { send_export(:json, "application/json; charset=utf-8") }
    end
  end

  private

  def send_export(format, type)
    send_data RawDataExporter.new(@raw_data, format:).call,
              type:, filename: "#{@project.title.parameterize}-donnees-brutes-#{Date.current.iso8601}.#{format}"
  end
end
