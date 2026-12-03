# Libellé Gmail associé à un projet (#7). Il appartient à une boîte reliée : un membre associe ses propres
# libellés au projet, et les fils qui les portent sont importés à son nom. On l'identifie par son identifiant
# Gmail (« Label_12 »), stable quand l'utilisateur renomme le libellé ; le nom n'est qu'un affichage,
# rafraîchi à chaque synchronisation.
class ProjectLabel < ApplicationRecord
  belongs_to :project
  belongs_to :mail_account

  validates :gmail_label_id, presence: true, uniqueness: { scope: %i[project_id mail_account_id] }
end
