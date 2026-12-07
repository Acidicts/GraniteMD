# == Schema Information
#
# Table name: teams
#
#  id              :bigint           not null, primary key
#  name            :string
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  organisation_id :bigint           not null
#  public_id       :string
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
FactoryBot.define do
  factory :team do
    association :user
    association :organisation
    name { "My Team" }
  end
end
