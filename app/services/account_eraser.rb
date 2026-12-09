# Supprime un compte et ses données personnelles (#165). Lancé par EraseAccountJob, une fois le compte verrouillé.
# - Un projet dont l'utilisateur est le seul membre est supprimé (ProjectEraser).
# - Dans un projet partagé, il le quitte ; s'il en était le propriétaire, un autre membre le devient. Ses mails
#   rattachés à un projet qui continue passent à un membre de ce projet : ils sont les données du projet.
# - Ses boîtes Gmail sont déliées (accès révoqué chez Google), puis supprimées avec leurs identifiants.
# - Ses autres mails sont effacés, puis le compte avec ses conversations avec l'assistant et ses invitations.
class AccountEraser
  # revoker : passé à GmailAccountUnlinker (les tests passent un faux)
  def initialize(user, revoker: nil)
    @user = user
    @revoker = revoker
  end

  def call
    @user.projects.to_a.each { |project| leave_or_erase(project) }
    hand_over_emails
    @user.mail_accounts.each do |account|
      GmailAccountUnlinker.new(account, revoker: @revoker).call
      account.destroy!
    end
    @user.emails.reload.each(&:destroy!)
    @user.reload.destroy!
  end

  private

  def leave_or_erase(project)
    others = project.memberships.where.not(user: @user).order(:created_at).to_a
    return ProjectEraser.new(project).call if others.empty?

    mine = project.memberships.find_by!(user: @user)
    if mine.role == "owner" && others.none? { |membership| membership.role == "owner" }
      others.first.update!(role: "owner")
    end
    mine.destroy!
  end

  # Chaque mail encore rattaché à un projet passe à un propriétaire de ce projet ; un mail que le projet avait
  # retiré n'en fait plus partie : il est effacé avec les autres
  def hand_over_emails
    @user.emails.includes(project_emails: { project: :memberships }).find_each do |email|
      heir = email.project_emails.select { |link| link.removed_at.nil? }.flat_map { |link| link.project.memberships }
                  .find { |membership| membership.role == "owner" && membership.user_id != @user.id }
      email.update_columns(user_id: heir.user_id, mail_account_id: nil) if heir
    end
  end
end
