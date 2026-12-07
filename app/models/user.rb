# == Schema Information
#
# Table name: users
#
#  id                     :bigint           not null, primary key
#  email_address          :string           not null
#  first_name             :string
#  last_name              :string
#  password_digest        :string           not null
#  role                   :integer
#  setup                  :boolean
#  username               :string
#  created_at             :datetime         not null
#  updated_at             :datetime         not null
#  organisation_locked_id :bigint
#
# Indexes
#
#  index_users_on_email_address           (email_address) UNIQUE
#  index_users_on_organisation_locked_id  (organisation_locked_id)
#  index_users_on_username_trgm           (username gin_trgm_ops) USING gin
#
# Foreign Keys
#
#  fk_rails_...  (organisation_locked_id => organisations.id)
#
class User < ApplicationRecord
  PASSWORD_RESET_TOKEN_TTL = 15.minutes
  SSO_LOGIN_TOKEN_TTL = 15.minutes
  DEFAULT_STORAGE = 50.megabytes

  has_secure_password
  has_many :sessions, dependent: :destroy

  has_many :roadmap_tasks, foreign_key: :assignee_id, inverse_of: :assignee, dependent: :nullify

  has_and_belongs_to_many :workspaces
  has_and_belongs_to_many :organisations

  has_and_belongs_to_many :teams

  has_many :organisation_memberships, dependent: :destroy

  has_many :notifications, dependent: :destroy

  has_many :audits, as: :auditable, dependent: :destroy

  before_destroy :inherit_owner_orgs, prepend: true

  generates_token_for :password_reset, expires_in: PASSWORD_RESET_TOKEN_TTL do
    password_digest
  end

  generates_token_for :sso_login, expires_in: SSO_LOGIN_TOKEN_TTL do
    password_digest
  end

  has_one_attached :pfp_image do |attachable|
    attachable.variant :thumb, resize_to_limit: [ 400, 400 ], format: :webp, saver: { quality: 75, strip: true }
    attachable.variant :display, resize_to_limit: [ 1200, 1200 ], format: :webp, saver: { quality: 78, strip: true }
  end

  normalizes :email_address, with: ->(e) { e.strip.downcase }
  normalizes :username, with: ->(u) { u.strip.downcase }

  before_validation :set_username, if: -> { username.to_s.strip.blank? }

  validates :username, uniqueness: { case_sensitive: false, message: "Username in Use" }, presence: true
  validates :email_address, uniqueness: { message: "Email in Use" }, presence: true
  validates :password,
            length: { minimum: 8 },
            format: {
              with: /\A(?=.*[a-z])(?=.*[A-Z])(?=.*\d)(?=.*[^A-Za-z0-9\s]).+\z/,
              message: "must include an uppercase letter, a lowercase letter, a number, and a special character"
            },
            if: -> { password.present? }
  validates :password_confirmation, presence: true, if: -> { password.present? }

  belongs_to :organisation_locked, class_name: "Organisation", optional: true

  attribute :setup, :boolean, default: true

  attribute :first_name, :string, default: ""
  attribute :last_name, :string, default: ""

  encrypts :first_name
  encrypts :last_name

  encrypts :email_address, deterministic: true
  validate :pfp_image_content_type
  validate :pfp_image_size

  attribute :greet_email, :boolean, default: false
  after_create_commit :send_greet_email, if: :greet_email

  scope :fuzzy_search, ->(term) {
    normalized = term.to_s.strip
    return all if normalized.blank?

    where("users.username ILIKE ?", "%#{ActiveRecord::Base.sanitize_sql_like(normalized.downcase)}%")
  }

  enum :role, {
    user:       0, # Standard User
    admin:      1, # Operations (Org Approval)
    superadmin: 2  # Creates Admin
  }, default: :user

  def admin?
    super || superadmin?
  end

  def available_storage
    DEFAULT_STORAGE - self.used_storage.to_i.bytes
  end

  def total_storage
    DEFAULT_STORAGE
  end

  def used_storage
    self.workspaces.sum(&:get_storage_use)
  end

  def pfp_image_content_type
    return unless pfp_image.attached?

    type = pfp_image.blob.content_type.to_s
    if ![ "image/jpeg", "image/png", "image/gif", "image/webp" ].include?(type)
      errors.add(:base, "must be an image (jpg, png, gif, webp)")
    end
  end

  def pfp_image_size
    return unless pfp_image.attached?

    if pfp_image.byte_size >= 2.megabytes
      errors.add(:base, "must be less than 2MB")
    end
  end

  def send_greet_email
    if setup
      EmailMailer.send_email(
        to: email_address,
        subject: "Welcome to GraniteMD",
        body: "Welcome to GraniteMD get started <a href=\"#{dashboard_url}\">here</a>"
      ).deliver_later(priority: 5)
    else
      EmailMailer.send_email(
        to: email_address,
        subject: "You've been invited to GraniteMD",
        body: "You've been invited to GraniteMD. Get started <a href=\"#{sso_login_url}?email_address=#{CGI.escape(email_address)}\">here</a>"
      ).deliver_later(priority: 5)
    end
  end

  private

  # Code for setting new owner for orgs when user account is deleted
  def inherit_owner_orgs
    memberships = organisation_memberships.where(status: :accepted, role: :owner)
    memberships.find_each do |membership|
      organisation = membership.organisation
      replacement = organisation.organisation_memberships
                                .where(status: :accepted, role: %i[ admin member ])
                                .where.not(id: membership.id)
                                .order(role: :desc, created_at: :asc)
                                .first
      new_user = replacement&.user

      membership.update!(role: :unaffiliated)
      organisation.update!(owner: new_user)
      organisation.check_member_synced
    end
  end

  def dashboard_url
    URI.join(ENV.fetch("APP_HOST") { Granitemd.app_host(env_key: "APP_HOST", default: "granitemd.bing-bong.uk") }, "dashboard").to_s
  end

  def sso_login_url
    URI.join(ENV.fetch("APP_HOST") { Granitemd.app_host(env_key: "APP_HOST", default: "granitemd.bing-bong.uk") }, "sso-login").to_s
  end

  def set_username
    return unless username.to_s.strip.blank?

    self.username = "user_#{SecureRandom.hex(12)}"
  end
end
