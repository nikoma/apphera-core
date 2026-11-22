module Api
  module V1
    # X (Twitter) endpoints.
    #
    # * Posting, replies, retweets and the home timeline use X API v2 through the
    #   `x` gem with OAuth 1.0a user context: the partner's app keys
    #   (TwitterAppCredential) plus the end user's tokens (TwitterCredential).
    # * Stored-tweet queries read the tweets table that the Twitter ingestion
    #   service fills.
    # * Aggregate stats are proxied to that ingestion service (APPHERA_TWITTER_API).
    class TwitterController < BaseController
      MAX_PER_PAGE = 100

      rescue_from X::Error do |e|
        render status: :bad_gateway, json: { message: "X API error", error: e.message }
      end

      # --- Stats from the ingestion service -------------------------------

      def followers_count = proxy_stats("/tweets/followers_count")
      def followers_average = proxy_stats("/tweets/followers_average")
      def user_followers_ranking = proxy_stats("/user_followers_ranking")
      def users_count = proxy_stats("/tweets/users/count")
      def newest = proxy_stats("/tweets/newest")

      # --- Stored tweets ---------------------------------------------------

      def user_tweets
        render_page Tweet.where(twitter_user_id: params[:user_id])
      end

      def tweet_search
        from = params[:start].presence || 1000.days.ago
        to = params[:end].presence || Date.tomorrow
        render_page Tweet.matching(params[:search]).where(created_at: from..to)
      end

      # --- Publishing (X API v2) ----------------------------------------------

      # POST /twitter/tweet
      #   tweet[body], tweet[c_user_id], optional tweet[in_reply_to] or tweet[retweet_id]
      def tweet
        tweet = params.require(:tweet)
        client = x_client_for(tweet[:c_user_id]) or return

        if tweet[:retweet_id].present?
          me = client.get("users/me")
          render json: client.post("users/#{me.dig("data", "id")}/retweets", { tweet_id: tweet[:retweet_id].to_s }.to_json)
        else
          body = { text: tweet[:body].to_s }
          body[:reply] = { in_reply_to_tweet_id: tweet[:in_reply_to].to_s } if tweet[:in_reply_to].present?
          render json: client.post("tweets", body.to_json)
        end
      end

      # GET /twitter/timeline/:c_user_id
      def read_timeline
        client = x_client_for(params[:c_user_id]) or return
        me = client.get("users/me")
        render json: client.get("users/#{me.dig("data", "id")}/timelines/reverse_chronological?max_results=100")
      end

      # --- Partner app credentials (consumer key/secret) -----------------------

      def get_app_credentials
        render json: current_user.twitter_app_credential
      end

      def set_app_credentials
        credential = TwitterAppCredential.new(app_credential_params.merge(api_partner_id: current_user.id))
        render json: credential.save
      end

      def update_app_credentials
        credential = current_user.twitter_app_credential or return render_missing_app
        render json: credential.update(app_credential_params)
      end

      def delete_app_credentials
        credential = current_user.twitter_app_credential or return render_missing_app
        render json: credential.delete
      end

      # --- End-user credentials (OAuth tokens) ---------------------------------

      def set_credentials
        attrs = params.require(:twitter_credential).permit(:account_id, :c_user_id, :oauth_token, :oauth_secret,
                                                           :expires, :organization_id, :twitter_id)
        account = current_user.accounts.find(attrs[:account_id])
        account.twitter_credentials.create!(attrs.except(:account_id))
        render json: { message: "stored twitter credentials for account: #{account.id}" }
      end

      def get_credentials
        render json: current_user.accounts.find(params[:account_id]).twitter_credentials
      end

      def delete_credentials
        credential = current_user.accounts.find(params[:account_id]).twitter_credentials.find_by(c_user_id: params[:id])
        return render(status: :not_found, json: { message: "record not found" }) unless credential

        credential.destroy
        render json: { message: "Record deleted" }
      end

      private

      def x_client_for(c_user_id)
        app = current_user.twitter_app_credential
        user = TwitterCredential.where(account_id: current_user.accounts.select(:id)).find_by(c_user_id: c_user_id)
        unless app && user
          render status: :unprocessable_entity, json: { message: "Could not find user credentials." }
          return
        end

        X::Client.new(api_key: app.consumer_key, api_key_secret: app.consumer_secret,
                      access_token: user.oauth_token, access_token_secret: user.oauth_secret,
                      base_url: ENV.fetch("X_API_BASE_URL", "https://api.x.com/2/"))
      end

      def app_credential_params
        params.require(:twitter_app_credential).permit(:consumer_key, :consumer_secret)
      end

      def render_missing_app
        render status: :not_found, json: { message: "No twitter app credentials stored." }
      end

      def render_page(scope)
        paginate scope.count, MAX_PER_PAGE do |limit, offset|
          render json: scope.order(:id).limit(limit).offset(offset)
        end
      end

      def proxy_stats(path)
        base = ENV["APPHERA_TWITTER_API"]
        return render(status: :service_unavailable, json: { message: "APPHERA_TWITTER_API is not configured" }) if base.blank?

        response = HTTParty.get(URI.join(base.end_with?("/") ? base : "#{base}/", path.delete_prefix("/")).to_s,
                                headers: { "apikey" => ENV.fetch("APPHERA_TWITTER_API_KEY", "") }, timeout: 15)
        render json: response.body, status: response.code
      end
    end
  end
end
