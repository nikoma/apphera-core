module Api
  module V1
    # Google+ was shut down in April 2019 and its API has no successor, so these
    # endpoints report 410 Gone. Previously collected GooglePlusPerson rows remain.
    class GooglePlusController < BaseController
      %i[people_search people_track people_untrack people_activities
         activity_plusones activity_reshares activity_comments].each do |action|
        define_method(action) do
          render status: :gone, json: { message: "Google+ was shut down in 2019; its API is no longer available." }
        end
      end
    end
  end
end
