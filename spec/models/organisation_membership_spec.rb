require 'rails_helper'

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
RSpec.describe OrganisationMembership, type: :model do
  describe "factory" do
    it "is valid with factory attributes" do
      expect(build(:organisation_membership)).to be_valid
    end
  end

  describe "associations" do
    it "belongs to an organisation" do
      association = OrganisationMembership.reflect_on_association(:organisation)

      expect(association.macro).to eq(:belongs_to)
    end

    it "belongs to a user" do
      association = OrganisationMembership.reflect_on_association(:user)

      expect(association.macro).to eq(:belongs_to)
    end
  end

  describe "enums" do
    it "defines the expected statuses" do
      expect(OrganisationMembership.statuses).to eq(
        "pending" => 0,
        "rejected" => 1,
        "accepted" => 2,
        "removed" => 3
      )
    end

    it "defaults status to pending" do
      expect(OrganisationMembership.new.status).to eq("pending")
    end

    it "defines the expected roles" do
      expect(OrganisationMembership.roles).to eq(
        "unaffiliated" => 0,
        "reader" => 1,
        "member" => 2,
        "admin" => 3,
        "owner" => 4
      )
    end

    it "defaults role to unaffiliated" do
      expect(OrganisationMembership.new.role).to eq("unaffiliated")
    end
  end

  describe "validations" do
    it "requires a unique user within the same organisation" do
      organisation = create(:organisation)
      user = create(:user)
      create(:organisation_membership, organisation: organisation, user: user)

      duplicate = build(:organisation_membership, organisation: organisation, user: user)

      expect(duplicate).not_to be_valid
      expect(duplicate.errors[:user_id]).to be_present
    end

    it "allows the same user in different organisations" do
      user = create(:user)
      create(:organisation_membership, organisation: create(:organisation), user: user)

      other_membership = build(:organisation_membership, organisation: create(:organisation), user: user)

      expect(other_membership).to be_valid
    end
  end

  describe "add_to_organisation callback" do
    it "adds the user to the organisation when status becomes accepted" do
      organisation = create(:organisation)
      user = create(:user)
      membership = create(:organisation_membership, organisation: organisation, user: user, status: :pending)

      membership.update!(status: :accepted)

      expect(organisation.users.reload).to include(user)
    end

    it "adds the user to the organisation when created as accepted" do
      organisation = create(:organisation)
      user = create(:user)

      create(:organisation_membership, organisation: organisation, user: user, status: :accepted)

      expect(organisation.users.reload).to include(user)
    end

    it "does not add the user when status changes to a non-accepted status" do
      organisation = create(:organisation)
      user = create(:user)
      membership = create(:organisation_membership, organisation: organisation, user: user, status: :pending)

      membership.update!(status: :rejected)

      expect(organisation.users.reload).not_to include(user)
    end

    it "does not duplicate the user if they are already in the organisation" do
      organisation = create(:organisation)
      user = create(:user)
      organisation.users << user

      expect {
        create(:organisation_membership, organisation: organisation, user: user, status: :accepted)
      }.not_to change { organisation.users.reload.count }
    end
  end
end
