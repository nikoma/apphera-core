module Api
  module V1
    # Base for the JSON API. Callers are ApiPartner records authenticated by
    # their token, sent as `Authorization: Bearer <token>` (preferred) or a
    # `token` query/body parameter. Inside controllers, `current_user` is the
    # authenticated ApiPartner (which has_many :accounts).
    class BaseController < ActionController::Base
      protect_from_forgery with: :null_session
      include CleanPagination

      before_action :authenticate_api_user!

      rescue_from ActiveRecord::RecordNotFound do
        render status: :not_found, json: { message: "Record not found" }
      end
      rescue_from ActionController::ParameterMissing do |e|
        render status: :bad_request, json: { message: e.message }
      end

      attr_reader :current_user
      helper_method :current_user

      private

      def authenticate_api_user!
        token = request.authorization.to_s[/\ABearer (.+)\z/, 1] || params[:token]
        @current_user = ApiPartner.find_by(token: token) if token.present?
        render status: :unauthorized, json: { message: "Invalid or missing API token" } unless @current_user
      end

    end
  end
end
