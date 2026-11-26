class SessionsController < ApplicationController
  allow_unauthenticated_access only: %i[ new create sso ]
  before_action :redirect_if_authenticated, only: %i[ new create ]
  rate_limit to: 10, within: 3.minutes, only: :create, with: -> { redirect_to login_path, alert: "Try again later." }
  layout "home"

  def new
  end

  def sso
    return redirect_to dashboard_path, info: "You are already logged in Silly Billy!" if current_user

    if request.get?
      if params[:token].present?
        user = User.find_by_token_for(:sso_login, params[:token])
        if user
          start_new_session_for user
          return redirect_to after_authentication_url
        end

        redirect_to sso_login_path, alert: "SSO link is invalid or has expired."
      else
        render "sessions/sso"
      end
    elsif request.post?
      email_address = params[:email_address].to_s.strip.downcase
      user = User.find_by(email_address: email_address)
      unless user
        return redirect_to sso_login_path, notice: "A SSO Email has been sent if the User Exists"
      end

      EmailMailer.send_email(
        to: email_address,
        subject: "Single Sign On Link",
        body: "<p>A sso link was requested for your GraniteMD account.</p>
        <a href='#{sso_login_url(token: user.generate_token_for(:sso_login))}'>Login</a>
        <p>This link expires #{User::SSO_LOGIN_TOKEN_TTL.inspect} after it was sent.</p>
        <p>If you did not request it, no changes have been made and you can ignore this email.</p>"
      ).deliver_later(priority: 1)
      redirect_to sso_login_path, notice: "A SSO Email has been sent if the User Exists"
    end
  end

  def create
    if user = User.authenticate_by(params.permit(:email_address, :password))
      start_new_session_for user
      redirect_to after_authentication_url
    else
      redirect_to login_path, alert: "Try another email address or password."
    end
  end

  def destroy
    terminate_session
    redirect_to login_path, status: :see_other
  end

  private
  def redirect_if_authenticated
    redirect_to after_authentication_url if authenticated?
  end
end
