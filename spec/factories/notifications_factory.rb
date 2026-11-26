# == Schema Information
#
# Table name: notifications
#
#  id         :bigint           not null, primary key
#  message    :text
#  read       :boolean
#  title      :string
#  urgency    :integer
#  created_at :datetime         not null
#  updated_at :datetime         not null
#  user_id    :bigint           not null
#
# Indexes
#
#  index_notifications_on_user_id  (user_id)
#
# Foreign Keys
#
#  fk_rails_...  (user_id => users.id)
#
FactoryBot.define do
  factory :notification do
    association :user
    read { false }
    title { "MyString" }
    message { "MyText" }
    urgency { 1 }
  end
end
