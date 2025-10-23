class Schedule < ApplicationRecord
  belongs_to :user
  belongs_to :friend, optional: true
end
