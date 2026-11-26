# == Schema Information
#
# Table name: organisations
#
#  id                          :bigint           not null, primary key
#  name                        :string
#  created_at                  :datetime         not null
#  updated_at                  :datetime         not null
#  organisation_application_id :bigint
#  owner_id                    :integer
#  public_id                   :string
#
# Indexes
#
#  index_organisations_on_organisation_application_id  (organisation_application_id)
#  index_organisations_on_public_id                    (public_id) UNIQUE
#
# Foreign Keys
#
#  fk_rails_...  (organisation_application_id => organisation_applications.id)
#
class Organisation < ApplicationRecord
  belongs_to :organisation_application, optional: true
  DEFAULT_STORAGE = 50.megabytes

  belongs_to :owner, class_name: "User", foreign_key: "owner_id", optional: true

  attribute :name, :string

  has_and_belongs_to_many :users
  has_many :workspaces
  has_many :organisation_memberships, dependent: :destroy

  has_many :audits, as: :auditable, dependent: :destroy

  normalizes :public_id, with: ->(u) { u.strip.downcase }
  validates :public_id, uniqueness: { case_sensitive: false }

  before_validation :ensure_public_id, if: -> { public_id.blank? }
  before_validation :ensure_members_invited, if: -> { member_sync_needed? }

  has_one_attached :image do |attachable|
    attachable.variant :list, resize_to_limit: [ 400, 400 ], format: :webp, saver: { quality: 75, strip: true }
    attachable.variant :full, resize_to_limit: [ 1200, 1200 ], format: :webp, saver: { quality: 78, strip: true }
  end

  # Short URLs (/dashboard/organisations/:public_id) use the public id,
  # mirroring Workspace#to_param.
  def to_param
    public_id.presence || id&.to_s
  end

  def total_storage
    DEFAULT_STORAGE
  end

  def check_member_synced
    return unless member_sync_needed?
    ensure_members_invited
  end

  private

  def ensure_public_id
    loop do
      self.public_id = SecureRandom.alphanumeric(8).downcase
      break unless self.class.where("LOWER(public_id) = ?", public_id).exists?
    end
  end

  def member_sync_needed?
    accepted_membership_user_ids = organisation_memberships.where(status: :accepted).select(:user_id)
    users.where.not(id: accepted_membership_user_ids).exists? ||
      User.where(id: accepted_membership_user_ids).where.not(id: users.select(:id)).exists?
  end

  def ensure_members_invited
    users.where.not(id: organisation_memberships.select(:user_id)).find_each do |user|
      role = user.id == owner_id ? :owner : :member
      begin
        organisation_memberships.create!(user: user, status: :accepted, role: role)
      rescue ActiveRecord::RecordNotUnique, ActiveRecord::RecordInvalid
        next
      end
    end

    User.where(id: organisation_memberships.where(status: :accepted).select(:user_id))
        .where.not(id: users.select(:id))
        .find_each do |user|
          begin
            users << user
          rescue ActiveRecord::RecordNotUnique
            next
          end
        end
  end
end
