# Finds Facebook Pages matching a keyword and stores them as FacebookItems.
#
# Facebook removed public post search in 2018; Page search is what remains.
# It requires the "Page Public Metadata Access" feature on the app.
class FacebookSearchWorker
  include Sidekiq::Job

  FIELDS = "id,name,link,location,verification_status,fan_count,category_list".freeze

  def perform(id)
    keyword = Keyword.find(id)
    results = FacebookGraph.api(FacebookGraph.app_token).get_object("pages/search", q: keyword.name, fields: FIELDS)
    results.each { |page| FacebookItem.create!(keyword_id: keyword.id, body: page) }
  end
end
