class Dashboard::Organisations::MembersController < Dashboard::OrganisationsController
  before_action :set_organisation, only: %i[ index show invite create_invite ]
  before_action :require_org_admin, only: %i[ invite create_invite ]

  def index
    @workspaces = @organisation.workspaces.order(name: :asc)
    @workspace_content = "dashboard/organisations/members/index"

    per_page = [ [ 50, (params[:paginator].to_s.strip.blank? ? 10 : params[:paginator]).to_i ].min, 1 ].max
    current_page = [ 1, params[:page].to_i ].max
    search_term = params[:search_term].to_s.strip

    @organisation.check_member_synced

    members = User.joins(:organisation_memberships)
                  .where(organisation_memberships: { organisation_id: @organisation.id })
                  .order(:username, :id)
    members = members.fuzzy_search(search_term)
    @members = members.offset((current_page - 1) * per_page)
                      .limit(per_page)
    @organisation_memberships_by_user_id = @organisation.organisation_memberships
                                                        .where(user_id: @members.select(:id))
                                                        .order(:status)
                                                        .index_by(&:user_id)

    if turbo_frame_request_id == "workspace_show_content-members"
      render partial: "dashboard/organisations/members/members_frame", layout: false
    else
      render "dashboard/organisations/show" unless turbo_frame_request?
    end
  end

  def show
    @workspaces = @organisation.workspaces.order(name: :asc)
    @workspace_content = "dashboard/organisations/members/show"
    render "dashboard/organisations/show" unless turbo_frame_request?
  end

  def create_invite
    permitted = user_params
    role = invite_role
    @invite_role = role || params.dig(:user, :role).to_s
    organisation_locked = organisation_locked_param
    @invite_organisation_locked = organisation_locked.present?

    return redirect_to dashboard_organisation_members_path(@organisation), alert: "You cannot invite a user with this role" unless role
    return redirect_to dashboard_organisation_members_path(@organisation), alert: "Only organisation owners can invite admins" if role == "admin" && !org_owner?

    if permitted[:email_address].to_s.blank?
      @user ||= User.new(email_address: permitted[:email_address])
      flash.now[:alert] = "Email Address is blank."
      return render_invite(status: :unprocessable_content)
    end

    user = User.find_by(email_address: permitted[:email_address].strip.downcase)

    return redirect_to dashboard_organisation_members_path(@organisation), alert: "You cannot invite an existing user as organisation locked" if organisation_locked && user
    return redirect_to dashboard_organisation_members_path(@organisation), alert: "You cannot invite an organisation locked user" if user&.organisation_locked_id.present?

    invite_failed = nil

    begin
      ActiveRecord::Base.transaction do
        if user && @organisation.users.exists?(user.id)
          existing_memberships = user.organisation_memberships.where(organisation: @organisation)
          if existing_memberships.none?
            backfill_role = @organisation.owner_id == user.id ? "owner" : "member"
            user.organisation_memberships.create!(organisation: @organisation, status: :accepted, role: backfill_role)
            invite_failed = :invite_backfilled
            break
          elsif existing_memberships.where(status: %i[rejected removed]).exists?
            @organisation.users.delete(user)
          end
        end

        if user.nil?
          user = User.new(permitted.merge(setup: false, organisation_locked: organisation_locked, password_digest: BCrypt::Password.create(SecureRandom.hex(32)), greet_email: true))
          unless user.save
            @user = user
            @user.organisation_locked = nil
            flash.now[:alert] = user.errors.full_messages.to_sentence.presence || "Failed to create user"
            invite_failed = :unprocessable_content
            raise ActiveRecord::Rollback
          end
        end

        memberships = @organisation.organisation_memberships
        memberships_invitable = memberships.where(status: [ :removed, :rejected ])
        membership_invitable = memberships_invitable.find_by(user: user) if memberships_invitable.any?

        if @organisation.organisation_memberships.where(user: user).where.not(status: %i[removed rejected]).exists?
          invite_failed = :already_member
          raise ActiveRecord::Rollback
        end

        if membership_invitable
          unless membership_invitable.update(status: :pending, role: role)
            @user = User.new(email_address: permitted[:email_address], greet_email: true)
            flash.now[:alert] = membership_invitable.errors.full_messages.to_sentence.presence || "Failed to invite user"
            invite_failed = :unprocessable_content
            raise ActiveRecord::Rollback
          end
        else
          membership = user.organisation_memberships.new(organisation: @organisation, role: role)
          unless membership.save
            @user = User.new(email_address: permitted[:email_address], greet_email: true)
            flash.now[:alert] = membership.errors.full_messages.to_sentence.presence || "Failed to invite user"
            invite_failed = :unprocessable_content
            raise ActiveRecord::Rollback
          end
        end

        user.notifications.create!(title: "Invited To #{@organisation.name} by #{current_user.username}", message: "You have been invited to #{@organisation.name} as a #{role}", urgency: 6)
      end
    rescue ActiveRecord::RecordNotUnique
      @user ||= User.new(email_address: permitted[:email_address])
      @user.organisation_locked = nil if @user.organisation_locked.present?
      flash.now[:alert] = "This invite could not be completed. Please try again."
      return render_invite(status: :unprocessable_content)
    end

    return redirect_to dashboard_organisation_members_path(@organisation), alert: "This user is already in the organisation" if invite_failed == :invite_backfilled
    return redirect_to dashboard_organisation_members_path(@organisation), alert: "This user is already invited to or in the organisation" if invite_failed == :already_member
    return render_invite(status: invite_failed) if invite_failed

    redirect_to dashboard_organisation_members_path(@organisation), notice: "Successfully invite user"
  end

  def invite
    @workspaces = @organisation.workspaces.order(name: :asc)
    @workspace_content = "dashboard/organisations/members/invite"
    @user = @organisation.users.new
    @invite_role = "member"
    @invite_organisation_locked = false
    render "dashboard/organisations/show" unless turbo_frame_request?
  end

  private

  def render_invite(status: :ok)
    @workspaces = @organisation.workspaces.order(name: :asc)
    @workspace_content = "dashboard/organisations/members/invite"
    @invite_organisation_locked = @invite_organisation_locked.nil? ? false : @invite_organisation_locked
    @user.organisation_locked = nil if @user&.organisation_locked.present?
    if turbo_frame_request?
      render :invite, status: status
    else
      render "dashboard/organisations/show", status: status
    end
  end

  def user_params
    # Organisation locked defines whether the organisation owns the account and whether that account can join other orgs or create personal workspaces
    params.require(:user).permit(:email_address)
  end

  def invite_role
    role = params.dig(:user, :role).to_s
    OrganisationMembership.roles.except("owner").key?(role) ? role : nil
  end

  def organisation_locked_param
    ActiveModel::Type::Boolean.new.cast(params.dig(:user, :organisation_locked)) ? @organisation : nil
  end
end
