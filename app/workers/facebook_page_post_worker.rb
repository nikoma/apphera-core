# Publishes a FacebookPagePost to its Page via the Graph API.
class FacebookPagePostWorker
  include Sidekiq::Job

  def perform(id)
    post = FacebookPagePost.find(id)
    graph = FacebookGraph.api(page_token_for(post))
    result = FacebookGraph.publish(graph, post.page_id, message: post.body, link: post.link, picture: post.picture)
    Rails.logger.info("[facebook] published page post #{post.id}: #{result.inspect}")
  end

  private

  # Pages are always published with a Page token. When post_as_user is set the
  # Page token is derived from the user's credential (they must manage the Page).
  def page_token_for(post)
    if post.post_as_user
      user_token = FacebookCredential.where(account_id: post.account_id).find_by!(c_user_id: post.c_user_id).access_token
      FacebookGraph.api(user_token).get_page_access_token(post.page_id)
    else
      FacebookPageCredential.where(account_id: post.account_id).find_by!(fb_id: post.page_id).access_token
    end
  end
end
