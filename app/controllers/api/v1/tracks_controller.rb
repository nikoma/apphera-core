module Api
  module V1
    # Collected mentions per keyword, paginated with Range headers (see CleanPagination).
    class TracksController < BaseController
      MAX_PER_PAGE = 100

      def index
        @tracks = Track.all
      end

      def facebook
        scope = Keyword.find(params[:keyword_id]).facebook_items
        paginate scope.count, MAX_PER_PAGE do |limit, offset|
          @facebook_items = scope.limit(limit).offset(offset)
        end
      end

      def youtube
        render_page YoutubeVideo.where(keyword_id: params[:keyword_id])
      end

      def twitter
        render_page Tweet.matching(Keyword.find(params[:keyword_id]).name)
      end

      def instagram
        render_page InstagramItem.where(keyword_id: params[:keyword_id])
      end

      def search
        market = Market.where(name: params[:market]).first
        render :json => Keyword.find(params[:keyword_id]).rankings.where(market: market).first
      end

      private

      def render_page(scope)
        paginate scope.count, MAX_PER_PAGE do |limit, offset|
          render json: scope.order(:id).limit(limit).offset(offset)
        end
      end
    end
  end
end
