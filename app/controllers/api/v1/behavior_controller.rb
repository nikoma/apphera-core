module Api
  module V1
    # Behavior classifier: same API as SentiController with its own model.
    class BehaviorController < BaseController
      include TextClassification

      private

      def classifier = TextClassifier.behavior
    end
  end
end
