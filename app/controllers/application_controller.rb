class ApplicationController < ActionController::Base
  # Temporarily disable browser restriction for development
  # allow_browser versions: :modern

  # Remove authentication requirement for development
  # before_action :authenticate_user!, except: [:index, :show]
  before_action :configure_permitted_parameters, if: :devise_controller?

  private

  def configure_permitted_parameters
    devise_parameter_sanitizer.permit(:sign_up, keys: [:name])
    devise_parameter_sanitizer.permit(:account_update, keys: [:name])
  end
end
