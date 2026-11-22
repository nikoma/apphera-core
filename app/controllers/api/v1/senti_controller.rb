module Api
  module V1
    # Sentiment classifier: classify/train/untrain arbitrary text, or bulk-train
    # from stored Yelp reviews by star rating.
    class SentiController < BaseController
      include TextClassification

      YELP = 5
      SAMPLE = 400

      def positive = train_from_reviews("positive", Review.where(rating: 5))
      def neutral = train_from_reviews("neutral", Review.where(rating: 3))
      def negative = train_from_reviews("negative", Review.where("rating < 3"))

      private

      def classifier = TextClassifier.sentiment

      def train_from_reviews(category, scope)
        scope.where(content_provider_id: YELP).where.not(body: [nil, ""]).limit(SAMPLE).pluck(:body).each do |body|
          classifier.train(category, body)
        end
        render json: { message: "training #{category} completed" }
      end
    end
  end
end
