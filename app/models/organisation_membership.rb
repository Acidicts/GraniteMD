# == Schema Information
#
# Table name: organisation_memberships
#
#  id              :bigint           not null, primary key
#  role            :integer
#  status          :integer
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  organisation_id :bigint           not null
#  user_id         :bigint           not null
#
# Indexes
#
#  index_organisation_memberships_on_organisation_id  (organisation_id)
#  index_organisation_memberships_on_user_id          (user_id)
#
# Foreign Keys
#
#  fk_rails_...  (organisation_id => organisations.id)
#  fk_rails_...  (user_id => users.id)
#
class OrganisationMembership < ApplicationRecord
  belongs_to :organisation
  belongs_to :user

  enum :status, {
    pending: 0,
    rejected: 1,
    accepted: 2,
    removed: 3
  }, default: :pending

  enum :role, {
    unaffiliated: 0,
    reader: 1,
    member: 2,
    admin: 3,
    owner: 4
  }, default: :unaffiliated

  validates :user_id, uniqueness: { scope: :organisation_id }

  after_commit :add_to_organisation, if: -> { saved_change_to_status?(to: "accepted") }

  private

  def add_to_organisation
    return if organisation.users.exists?(user.id)

    organisation.users << user
  rescue ActiveRecord::RecordNotUnique
    # Concurrent accept/insert can win the HABTM unique index race.
  end
end
