module Api
  module V1
    # Facebook Pages publishing, credentials and moderation via the Graph API (Koala).
    class FacebookController < BaseController
      rescue_from Koala::Facebook::APIError do |e|
        render status: :bad_gateway, json: { message: "Facebook API error", error: e.fb_error_message || e.message }
      end

      # POST /facebook/post: post with a stored token (must be a Page token;
      # Facebook removed posting to personal timelines in 2018).
      def facebook_post
        attrs = params.require(:facebook_post).permit(:account_id, :organization_id, :post_date, :token, :body,
                                                      :picture, :link, :name, :description)
        current_user.accounts.find(attrs[:account_id]) if attrs[:account_id].present?
        fp = FacebookPost.create!(attrs.merge(api_partner_id: current_user.id))
        if fp.post_date.present? && fp.post_date > Time.current
          FacebookPostWorker.perform_at(fp.post_date, fp.id)
          render json: { message: "Scheduled for: #{fp.post_date}" }
        else
          FacebookPostWorker.perform_async(fp.id)
          render json: { message: "queued message: #{fp.to_json}" }
        end
      end

      # POST /facebook/pages/post
      def page_post
        attrs = params.require(:facebook_page_post).permit(:account_id, :organization_id, :page_id, :post_date, :body,
                                                           :picture, :link, :description, :post_as_user, :c_user_id)
        account = current_user.accounts.find_by(id: attrs[:account_id])
        return render(status: :not_found, json: { message: "Please provide a valid account_id" }) unless account

        fp = FacebookPagePost.create!(attrs.merge(api_partner_id: current_user.id))
        if fp.post_date.present? && fp.post_date > Time.current
          FacebookPagePostWorker.perform_at(fp.post_date, fp.id)
        else
          FacebookPagePostWorker.perform_async(fp.id)
        end
        render json: { message: "queued message" }
      end

      def read_wall
        render json: page_graph(params[:account_id], params[:fb_id]).get_connections("me", "feed")
      end

      def read_wall_comments
        render json: page_graph(params[:account_id], params[:fb_id]).get_connections(
          "me", "feed",
          fields: "message,id,created_time,from,comments{message,from,created_time,comments{message,from,created_time}}"
        )
      end

      # --- Page credentials -------------------------------------------------

      def set_page_credentials
        account = account!(params[:account_id])
        FacebookPagesCredentialsWorker.perform_async(account.id, params[:user_access_token], params[:c_user_id].to_s)
        render json: { message: "requesting facebook credentials for account: #{account.id}" }
      end

      def set_page_credentials_short_token
        account = account!(params[:account_id])
        token = FacebookGraph.long_lived_token(params[:user_access_token], app_id: params[:app_id], app_secret: params[:app_secret])
        FacebookPagesCredentialsWorker.perform_async(account.id, token, params[:c_user_id].to_s)
        render json: { message: "requesting facebook credentials for account: #{account.id}" }
      end

      def set_page_credentials_from_c_user
        account = account!(params[:account_id])
        user = account.facebook_credentials.find_by!(c_user_id: params[:c_user_id])
        FacebookPagesCredentialsWorker.perform_async(account.id, user.access_token, user.c_user_id)
        render json: { message: "requesting facebook credentials for user: #{user.c_user_id}" }
      end

      def get_page_credentials
        render json: account!(params[:account_id]).facebook_page_credentials
      end

      def get_page_credentials_by_user
        render json: account!(params[:account_id]).facebook_credentials.find_by!(c_user_id: params[:c_user_id]).facebook_page_credentials
      end

      def delete_page_credentials
        credential = account!(params[:account_id]).facebook_page_credentials.find_by(fb_id: params[:fb_id])
        return render(status: :not_found, json: { message: "record not found" }) unless credential

        credential.destroy
        render json: { message: "Record deleted" }
      end

      # --- User credentials ---------------------------------------------------

      def set_credentials
        attrs = params.require(:facebook_credential).permit(:user_access_token, :account_id, :c_user_id, :app_id, :app_secret)
        account = account!(attrs[:account_id])
        token = FacebookGraph.long_lived_token(attrs[:user_access_token], app_id: attrs[:app_id], app_secret: attrs[:app_secret])
        credential = account.facebook_credentials.find_or_initialize_by(c_user_id: attrs[:c_user_id])
        credential.update!(access_token: token)
        render json: { message: "stored facebook credentials for account: #{account.id}" }
      end

      def get_all_credentials
        render json: account!(params[:account_id]).facebook_credentials
      end

      def get_credentials
        render json: account!(params[:account_id]).facebook_credentials.find_by(c_user_id: params[:c_user_id])
      end

      def delete_credentials
        credential = account!(params[:account_id]).facebook_credentials.find_by(c_user_id: params[:c_user_id])
        return render(status: :not_found, json: { message: "record not found" }) unless credential

        credential.destroy
        render json: { message: "Record deleted" }
      end

      # --- Moderation -------------------------------------------------------------

      def delete_post
        page_graph(params[:account_id], params[:fb_id]).delete_object(params[:post_id])
        render json: { message: "Post deleted" }
      end

      def post_comment
        c = params.require(:facebook_comment)
        page_graph(c[:account_id], c[:fb_id]).put_comment(c[:post_id], c[:body])
        render json: { message: "Commented on post" }
      end

      def reply_to_comment
        c = params.require(:facebook_comment_reply)
        graph = page_graph(c[:account_id], c[:fb_id])
        if graph.get_object(c[:comment_id], fields: "can_comment")["can_comment"]
          graph.put_comment(c[:comment_id], c[:body])
          render json: { message: "replied to comment" }
        else
          render status: :unprocessable_entity, json: { message: "comment does not accept replies" }
        end
      end

      def delete_comment
        page_graph(params[:account_id], params[:fb_id]).delete_object(params[:comment_id])
        render json: { message: "deleted comment" }
      end

      # POST /facebook/pages/settings: read or toggle Page visitor-posting settings.
      PAGE_SETTINGS = {
        "users-can-post" => "USERS_CAN_POST", "users-can-post-photos" => "USERS_CAN_POST_PHOTOS",
        "users-can-tag-photos" => "USERS_CAN_TAG_PHOTOS", "users-can-post-videos" => "USERS_CAN_POST_VIDEOS"
      }.freeze
      PAGE_SETTING_CHANGES = {
        "allow-posting" => ["USERS_CAN_POST", true], "allow-posting-photos" => ["USERS_CAN_POST_PHOTOS", true],
        "allow-tagging-photos" => ["USERS_CAN_TAG_PHOTOS", true], "allow-posting-videos" => ["USERS_CAN_POST_VIDEOS", true],
        "deny-posting" => ["USERS_CAN_POST", false], "deny-posting-photos" => ["USERS_CAN_POST_PHOTOS", false],
        "deny-tagging-photos" => ["USERS_CAN_TAG_PHOTOS", false], "deny-posting-videos" => ["USERS_CAN_POST_VIDEOS", false]
      }.freeze

      def pages_settings
        credential = account!(params[:account_id]).facebook_page_credentials.find_by(fb_id: params[:fb_id])
        unless credential
          return render(status: :unprocessable_entity,
                        json: { message: "You need to request a valid access token by calling the page credentials endpoint" })
        end

        graph = FacebookGraph.api(credential.access_token)
        query = params[:query]
        if query == "enabled-settings"
          render json: graph.get_connections(credential.fb_id, "settings")
        elsif (setting = PAGE_SETTINGS[query])
          entry = graph.get_connections(credential.fb_id, "settings").find { |s| s["setting"] == setting }
          render json: entry&.dig("value").to_json
        elsif (change = PAGE_SETTING_CHANGES[query])
          render json: graph.put_connections(credential.fb_id, "settings", option: { change[0] => change[1] }.to_json)
        else
          render status: :unprocessable_entity, json: { message: "unknown query", allowed: ["enabled-settings", *PAGE_SETTINGS.keys, *PAGE_SETTING_CHANGES.keys] }
        end
      end

      private

      def account!(id)
        current_user.accounts.find(id)
      end

      def page_graph(account_id, fb_id)
        FacebookGraph.api(account!(account_id).facebook_page_credentials.find_by!(fb_id: fb_id).access_token)
      end
    end
  end
end
