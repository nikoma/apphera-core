# Records search rankings for a keyword in a market (stored as a Ranking).
class BingKeywords
  include Sidekiq::Job

  def perform(keyword_id, market)
    keyword = Keyword.find(keyword_id)
    market_record = Market.find_by!(name: market)

    results = WebSearch.web(keyword.name, market: market_record.name).each_with_index.map do |r, i|
      { "ranking" => i + 1, "title" => r[:title], "link_text" => r[:display_url], "link" => r[:url] }
    end

    Ranking.create!(keyword_id: keyword.id, market_id: market_record.id,
                    ranks: { "date" => Time.current, "Keyword" => keyword.name, "results" => results })
  end
end
