# Données clés d'un projet sur l'accueil (#189) : mails rattachés, tâches à faire, pièces, suggestions de l'agent
# à examiner et date du dernier mail. Calculées pour tous les projets de l'accueil en une requête par chiffre.
#
#   overviews = ProjectOverview.for(projects)   # { project_id => ProjectOverview }
#   overviews[project.id].open_tasks            # 3
ProjectOverview = Struct.new(:mails, :open_tasks, :pieces, :suggestions, :last_mail_at, keyword_init: true) do
  def self.for(projects)
    ids = projects.map(&:id)
    counts = counts(ids)
    last_mails = Project.last_mail_dates(ids)

    ids.index_with do |id|
      new(**counts.transform_values { |by_project| by_project.fetch(id, 0) }, last_mail_at: last_mails[id])
    end
  end

  # { mails: { project_id => nombre }, open_tasks: …, pieces: …, suggestions: … }
  def self.counts(ids)
    {
      mails: ProjectEmail.active.where(project_id: ids).group(:project_id).count,
      open_tasks: Event.open_tasks.where(project_id: ids).group(:project_id).count,
      pieces: Document.pieces.where(project_id: ids).group(:project_id).count,
      suggestions: suggestion_counts(ids)
    }
  end

  # Suggestions à examiner sous un mail encore rattaché au projet, comme sous les mails de la Timeline
  def self.suggestion_counts(ids)
    Suggestion.to_examine.where(project_id: ids)
              .where(ProjectEmail.active.where("project_emails.project_id = suggestions.project_id")
                                 .where("project_emails.email_id = suggestions.email_id").arel.exists)
              .group(:project_id).count
  end
end
