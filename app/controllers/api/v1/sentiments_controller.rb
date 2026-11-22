module Api
  module V1
    class SentimentsController < BaseController
      def languages
        @lang = Sentiment.distinct.pluck(:language)
        render :json => @lang
      end

      def complex

        render json: DictionarySentiment.new.classify(params[:lang], params[:body])
      end

      def show
        render json: DictionarySentiment.new.classify(params[:lang], params[:body])
      end
    end
  end
end
