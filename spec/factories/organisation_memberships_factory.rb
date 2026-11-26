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
FactoryBot.define do
  factory :organisation_membership do
    association :organisation
    status { :rejected }
    role { :reader }
    association :user
  end
end
