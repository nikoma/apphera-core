module Api
  module V1
    class DashController < BaseController
      skip_before_action :authenticate_api_user!

      def index

      end

    end
  end
end

