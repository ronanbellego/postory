# Un mail tel qu'une boîte Gmail reliée le voit (#139) : ses identifiants Gmail (le mail et son fil) et les
# libellés que cette boîte y a posés lors de la dernière synchronisation. Le mail lui-même n'est stocké qu'une
# fois dans emails ; deux membres qui le reçoivent ont chacun leur ligne ici, sans s'écraser.
class MailboxMessage < ApplicationRecord
  belongs_to :email
  belongs_to :mail_account

  validates :gmail_message_id, presence: true, uniqueness: { scope: :mail_account_id }
  validates :gmail_thread_id, presence: true

  # Messages qui portent au moins l'un des libellés donnés (identifiants Gmail)
  scope :labeled, ->(label_ids) { where("mailbox_messages.label_ids && ARRAY[?]::varchar[]", Array(label_ids)) }
end
