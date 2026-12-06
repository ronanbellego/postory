module Ai
  class AnalysisContextEmailSelector
    MAX_RELATED_EMAILS = 300
    MAX_THREAD_MESSAGES = 12
    MAX_PROJECT_MESSAGES = 20

    def initialize(email:, project: nil)
      @email = email
      @project = project
    end

    def call
      selection_context
    end

    private

    def selection_context
      projects = associated_projects
      project = projects.one? ? projects.first : nil
      emails = related_emails(projects, project)
      thread_emails = current_thread_emails(emails)

      selection_result(projects, project, emails, thread_emails)
    end

    def selection_result(projects, project, emails, thread_emails)
      {
        projects: projects,
        project: project,
        emails: emails,
        thread_emails: thread_emails,
        messages: thread_messages(thread_emails),
        project_messages: project_messages(emails, thread_emails, project)
      }
    end

    def associated_projects
      return [@project] if @project

      direct_projects = @email.projects.to_a
      document_projects = @email.documents.includes(:project).map(&:project)

      (direct_projects + document_projects).uniq(&:id)
    end

    def related_emails(projects, project)
      return [@email] if projects.many?

      scope = project ? project_email_scope(project) : Email.where(user_id: @email.user_id)
      emails = scope.order(sent_at: :desc)
                    .limit(MAX_RELATED_EMAILS)
                    .to_a

      emails << @email unless emails.any? { |record| record.id == @email.id }
      emails.uniq(&:id)
    end

    # Mails en vigueur du projet (project.emails écarte les mails retirés) et mails sources de ses pièces
    def project_email_scope(project)
      direct_email_ids = project.emails.select(:id)
      document_email_ids = project.documents.where.not(email_id: nil).select(:email_id)

      Email.where(id: direct_email_ids)
           .or(Email.where(id: document_email_ids))
    end

    def current_thread_emails(emails)
      keys = Email.thread_keys(emails)
      current_key = keys[@email.id]

      emails.select { |message| keys[message.id] == current_key }
    end

    def thread_messages(thread_emails)
      thread_emails
        .reject { |message| message.id == @email.id }
        .sort_by { |message| message.sent_at || message.created_at }
        .last(MAX_THREAD_MESSAGES)
    end

    def project_messages(emails, thread_emails, project)
      return [] unless project

      thread_ids = thread_emails.map(&:id)

      emails.reject { |message| thread_ids.include?(message.id) }
            .sort_by { |message| message.sent_at || message.created_at }
            .last(MAX_PROJECT_MESSAGES)
    end
  end
end
