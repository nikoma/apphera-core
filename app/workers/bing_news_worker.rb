# Stores current news results for a keyword in a market (as a NewsItem).
class BingNewsWorker
  include Sidekiq::Job

  def perform(keyword_id, market)
    keyword = Keyword.find(keyword_id)
    market_record = Market.find_by!(name: market)

    results = WebSearch.news(keyword.name, market: market_record.name).each_with_index.map do |r, i|
      { "ranking" => i + 1, "title" => r[:title], "link_text" => r[:display_url], "link" => r[:url],
        "description" => r[:description], "published_at" => r[:published_at] }
    end

    NewsItem.create!(keyword_id: keyword.id, market_id: market_record.id,
                     body: { "date" => Time.current, "Keyword" => keyword.name, "results" => results })
  end
end
