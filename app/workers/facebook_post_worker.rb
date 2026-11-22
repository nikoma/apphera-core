# Publishes a FacebookPost using the token stored on it.
#
# Facebook removed publishing to personal timelines (publish_actions) in 2018,
# so the token must be a Page access token; "me" then resolves to that Page.
class FacebookPostWorker
  include Sidekiq::Job

  def perform(id)
    post = FacebookPost.find(id)
    graph = FacebookGraph.api(post.token)
    result = FacebookGraph.publish(graph, "me", message: post.body, link: post.link, picture: post.picture)
    Rails.logger.info("[facebook] published post #{post.id}: #{result.inspect}")
  end
end
