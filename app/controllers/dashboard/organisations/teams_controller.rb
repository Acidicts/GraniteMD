class Dashboard::Organisations::TeamsController < Dashboard::OrganisationsController
  before_action :set_organisation, only: %i[ index show edit create update new ]
  before_action :require_org_admin, only: %i[ new create edit update ]
  before_action :set_members, only: %i[ new create ]
  before_action :set_team, only: %i[ show edit update ]

  def index
    @teams = @organisation.teams.order(name: :asc)
    @workspaces = @organisation.workspaces.order(name: :asc)
    @workspace_content = "dashboard/organisations/teams/index"
    render "dashboard/organisations/show" unless turbo_frame_request?
  end

  def show
    @workspaces = @organisation.workspaces.order(name: :asc)
    @workspace_content = "dashboard/organisations/teams/show"
    render "dashboard/organisations/show" unless turbo_frame_request?
  end

  def edit
  end

  def create
    @team = @organisation.teams.new(team_params)
    @team.user = current_user
    @team.user_ids = permitted_member_ids

    if @team.save
      redirect_to dashboard_organisation_teams_path(@organisation), notice: "Team created"
    else
      render_new(status: :unprocessable_content)
    end
  end

  def update
  end

  def new
    @team = @organisation.teams.new(name: "")

    if turbo_frame_request_id == "workspace_show_content-members"
      render partial: "dashboard/organisations/teams/new", layout: false
    else
      @workspaces = @organisation.workspaces.order(name: :asc)
      @workspace_content = "dashboard/organisations/teams/new"
      render "dashboard/organisations/show" unless turbo_frame_request?
    end
  end

  private

  def render_new(status: :ok)
    @workspaces = @organisation.workspaces.order(name: :asc)
    @workspace_content = "dashboard/organisations/teams/new"
    if turbo_frame_request?
      render :new, status: status
    else
      render "dashboard/organisations/show", status: status
    end
  end

  def set_team
    @team = @organisation.teams.find_by(id: params[:id])
    return if @team

    redirect_to dashboard_organisation_teams_path(@organisation), alert: "Team not found."
  end

  def set_members
    memberships = @organisation.organisation_memberships.where(status: :accepted)
    @members = User.where(id: memberships.select(:user_id))
                   .with_attached_pfp_image
                   .order(:username, :id)
    @member_roles_by_user_id = memberships.where(user_id: @members.select(:id)).index_by(&:user_id).transform_values(&:role)
  end

  def permitted_member_ids
    selected_ids = Array(params.dig(:team, :user_ids)).reject(&:blank?).map(&:to_i)
    @members.where(id: selected_ids).pluck(:id)
  end

  def team_params
    params.require(:team).permit(:name, :team_icon)
  end
end
