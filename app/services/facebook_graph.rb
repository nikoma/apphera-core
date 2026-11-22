# Thin helpers around Koala (Facebook + Instagram Graph API).
module FacebookGraph
  module_function

  # Graph client for a user or page token. Passing the app secret makes Koala
  # sign calls with appsecret_proof, which Meta recommends for server calls.
  def api(access_token)
    Koala::Facebook::API.new(access_token, ENV["FACEBOOK_APP_SECRET"].presence)
  end

  def oauth(app_id = nil, app_secret = nil)
    Koala::Facebook::OAuth.new(app_id.presence || ENV["FACEBOOK_APP_ID"], app_secret.presence || ENV["FACEBOOK_APP_SECRET"])
  end

  # Swap a short-lived user token for a long-lived (~60 day) one.
  def long_lived_token(user_access_token, app_id: nil, app_secret: nil)
    oauth(app_id, app_secret).exchange_access_token_info(user_access_token)["access_token"]
  end

  # App access token ("app_id|app_secret") for app-level endpoints like /pages/search.
  def app_token
    ENV["FACEBOOK_APP_TOKEN"].presence || "#{ENV.fetch("FACEBOOK_APP_ID")}|#{ENV.fetch("FACEBOOK_APP_SECRET")}"
  end

  # Publish to a Page. Facebook no longer honours custom link previews
  # (picture/name/description), so: photo URL without a link -> /photos,
  # otherwise -> /feed with message + link (Facebook scrapes the preview).
  def publish(graph, target_id, message:, link: nil, picture: nil, published: true, scheduled_at: nil)
    schedule = scheduled_at ? { published: false, scheduled_publish_time: scheduled_at.to_i } : { published: published }
    if picture.present? && link.blank?
      graph.put_connections(target_id, "photos", { url: picture, caption: message }.merge(schedule).compact)
    else
      graph.put_connections(target_id, "feed", { message: message, link: link.presence }.merge(schedule).compact)
    end
  end
end
