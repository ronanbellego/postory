class Event < ApplicationRecord
  belongs_to :project
  belongs_to :contact, optional: true
  belongs_to :email, optional: true
end
