module Api
  module V1
    # Shared classify/train/untrain actions for the Bayesian classifiers.
    module TextClassification
      extend ActiveSupport::Concern

      def classify
        render json: { message: TextClassifier.classify(classifier, params.require(:body)) }
      end

      def train
        classifier.train(params.require(:category), params.require(:body))
        render json: { message: "Training data analyzed" }
      end

      def untrain
        classifier.untrain(params.require(:category), params.require(:body))
        render json: { message: "Tokens removed" }
      end
    end
  end
end
