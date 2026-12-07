require 'rails_helper'

RSpec.describe "Dashboard::Organisations::Teams", type: :request do
  describe "GET /index" do
    it "returns http success" do
      user = create(:user)
      organisation = create(:organisation)
      organisation.users << user unless organisation.users.include?(user)

      sign_in user
      get dashboard_organisation_teams_path(organisation)

      expect(response).to have_http_status(:success)
    end
  end

  describe "GET /new" do
    it "returns http success" do
      user = create(:user)
      organisation = create(:organisation)
      organisation.users << user unless organisation.users.include?(user)
      create(:organisation_membership, organisation: organisation, user: user, status: :accepted, role: :admin)

      sign_in user
      get new_dashboard_organisation_team_path(organisation)

      expect(response).to have_http_status(:success)
    end
  end

  describe "POST /create" do
    it "creates a team with selected organisation members" do
      user = create(:user)
      member = create(:user)
      organisation = create(:organisation)
      organisation.users << user unless organisation.users.include?(user)
      organisation.users << member unless organisation.users.include?(member)
      create(:organisation_membership, organisation: organisation, user: user, status: :accepted, role: :admin)
      create(:organisation_membership, organisation: organisation, user: member, status: :accepted, role: :member)

      sign_in user
      expect {
        post dashboard_organisation_teams_path(organisation), params: { team: { name: "Ops", user_ids: [ member.id ] } }
      }.to change(Team, :count).by(1)

      team = Team.order(:created_at).last
      expect(team.name).to eq("Ops")
      expect(team.organisation).to eq(organisation)
      expect(team.user).to eq(user)
      expect(team.users).to contain_exactly(member)
      expect(response).to redirect_to(dashboard_organisation_teams_path(organisation))
    end
  end
end
