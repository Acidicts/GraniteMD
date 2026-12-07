require 'rails_helper'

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
RSpec.describe Team, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end
