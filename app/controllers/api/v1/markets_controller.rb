module Api
  module V1
    class MarketsController < BaseController

      def index
        @markets = Market.all
      end

    end
  end
end
