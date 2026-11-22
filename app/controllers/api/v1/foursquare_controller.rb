module Api
  module V1
    class FoursquareController < BaseController
      # GET /foursquare/:acc/:org
      def index
        organization = current_user.accounts.find(params[:acc]).organizations.find(params[:org])
        render json: organization.foursquare_venues
      end
    end
  end
end
