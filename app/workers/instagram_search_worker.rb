# Collects recent public Instagram media for a keyword's hashtag via the
# Instagram Graph API (the legacy Instagram API was shut down in 2020).
#
# Needs an Instagram professional account connected to a Facebook Page:
#   INSTAGRAM_BUSINESS_ACCOUNT_ID  the IG user id used for hashtag queries
#   INSTAGRAM_ACCESS_TOKEN         a user/page token with instagram_basic and
#                                  the Instagram Public Content Access feature
class InstagramSearchWorker
  include Sidekiq::Job

  FIELDS = "id,caption,media_type,media_url,permalink,timestamp,like_count,comments_count".freeze

  def perform(id)
    keyword = Keyword.find(id)
    ig_user = ENV.fetch("INSTAGRAM_BUSINESS_ACCOUNT_ID")
    graph = FacebookGraph.api(ENV.fetch("INSTAGRAM_ACCESS_TOKEN"))

    tag = keyword.name.downcase.gsub(/[^[:alnum:]_]+/, "")
    hashtag = graph.get_object("ig_hashtag_search", user_id: ig_user, q: tag).first
    return unless hashtag

    graph.get_connections(hashtag["id"], "recent_media", user_id: ig_user, fields: FIELDS).each do |media|
      InstagramItem.create!(keyword_id: keyword.id, body: media)
    end
  end
end
