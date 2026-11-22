module Api
  module V1
    # GET /yelp?term=reiki&location=los+angeles  (or latitude/longitude)
    class YelpController < BaseController
      rescue_from YelpFusion::Error do |e|
        render status: :bad_gateway, json: { message: "Yelp API error", error: e.message }
      end

      def index
        render json: YelpFusion.search(
          term: params.require(:term), location: params[:location], latitude: params[:latitude],
          longitude: params[:longitude], limit: params.fetch(:limit, 50).to_i.clamp(1, 50),
          offset: params[:offset].to_i, locale: params[:locale]
        )
      end
    end
  end
end
