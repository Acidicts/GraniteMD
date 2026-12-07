# == Schema Information
#
# Table name: teams
#
#  id              :bigint           not null, primary key
#  name            :string
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  organisation_id :bigint           not null
#  user_id         :bigint           not null
#
# Indexes
#
#  index_teams_on_organisation_id  (organisation_id)
#  index_teams_on_user_id          (user_id)
#
# Foreign Keys
#
#  fk_rails_...  (organisation_id => organisations.id)
#  fk_rails_...  (user_id => users.id)
#
class Team < ApplicationRecord
  belongs_to :organisation
  belongs_to :user
  has_and_belongs_to_many :users

  attribute :public_id, :string
  attribute :name, :string

  normalizes :public_id, with: ->(u) { u.strip.downcase }
  normalizes :name, with: ->(n) { n.strip }
  validates :public_id, uniqueness: { case_sensitive: false }

  before_validation :ensure_public_id, if: -> { public_id.blank? }
  before_validation :ensure_name, if: -> { name.blank? }

  has_one_attached :team_icon do |attachable|
    attachable.variant :thumb, resize_to_limit: [ 400, 400 ], format: :webp, saver: { quality: 75, strip: true }
    attachable.variant :display, resize_to_limit: [ 1200, 1200 ], format: :webp, saver: { quality: 78, strip: true }
  end

  private

  def ensure_public_id
    loop do
      self.public_id = SecureRandom.alphanumeric(8).downcase
      break unless self.class.where("LOWER(public_id) = ?", public_id).exists?
    end
  end

  def ensure_name
    self.name = "team#{public_id}"
  end
end
