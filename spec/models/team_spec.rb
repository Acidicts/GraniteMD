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
  describe "factory" do
    it "is valid with factory attributes" do
      expect(build(:team)).to be_valid
    end

    it "persists" do
      expect { create(:team) }.to change(Team, :count).by(1)
    end
  end

  describe "associations" do
    it "belongs to an organisation" do
      expect(Team.reflect_on_association(:organisation).macro).to eq(:belongs_to)
    end

    it "belongs to a user" do
      expect(Team.reflect_on_association(:user).macro).to eq(:belongs_to)
    end

    it "has and belongs to many users" do
      expect(Team.reflect_on_association(:users).macro).to eq(:has_and_belongs_to_many)
    end
  end

  describe "public_id" do
    it "is generated before validation when blank" do
      team = build(:team, public_id: nil)

      expect(team).to be_valid
      expect(team.public_id).to be_present
    end

    it "normalizes by stripping and downcasing" do
      team = create(:team, public_id: "  AbC123  ")

      expect(team.public_id).to eq("abc123")
    end

    it "must be unique case-insensitively" do
      create(:team, public_id: "teamid1")
      duplicate = build(:team, public_id: "TEAMID1")

      expect(duplicate).not_to be_valid
      expect(duplicate.errors[:public_id]).to be_present
    end
  end

  describe "name" do
    it "keeps the provided name" do
      team = create(:team, name: "Platform")

      expect(team.name).to eq("Platform")
    end

    it "defaults to a team name based on the public id when blank" do
      team = create(:team, name: nil, public_id: "abc12345")

      expect(team.name).to eq("teamabc12345")
    end
  end
end
