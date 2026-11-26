require 'rails_helper'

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
RSpec.describe Notification, type: :model do
  describe "factory" do
    it "is valid with factory attributes" do
      expect(build(:notification)).to be_valid
    end
  end

  describe "validations" do
    it "requires a title" do
      notification = build(:notification, title: nil)

      expect(notification).not_to be_valid
      expect(notification.errors[:title]).to be_present
    end

    it "requires a message" do
      notification = build(:notification, message: nil)

      expect(notification).not_to be_valid
      expect(notification.errors[:message]).to be_present
    end
  end

  describe "defaults" do
    it "defaults read to false" do
      expect(Notification.new.read).to be(false)
    end

    it "defaults title to an empty string" do
      expect(Notification.new.title).to eq("")
    end

    it "defaults message to an empty string" do
      expect(Notification.new.message).to eq("")
    end
  end

  describe "associations" do
    it "belongs to a user" do
      association = Notification.reflect_on_association(:user)

      expect(association.macro).to eq(:belongs_to)
    end
  end
end
