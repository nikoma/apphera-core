# Web and news search for rankings, organization links and news.
#
# Uses the Brave Search API (the Bing Search APIs this was built on were
# retired in August 2025). Set BRAVE_SEARCH_API_KEY.
#
#   WebSearch.web("coffee vienna", market: "de-DE", limit: 50)
#   WebSearch.news("coffee", market: "en-US")
#
# Results are normalized to: { id:, title:, url:, display_url:, description:, published_at: }
module WebSearch
  BASE_URL = "https://api.search.brave.com/res/v1".freeze
  PAGE_SIZE = { web: 20, news: 50 }.freeze
  MAX_OFFSET = 9

  class Error < StandardError; end

  module_function

  def web(query, market: "en-US", limit: 50) = search(:web, query, market:, limit:)
  def news(query, market: "en-US", limit: 50) = search(:news, query, market:, limit:)

  def search(kind, query, market:, limit:)
    page_size = PAGE_SIZE.fetch(kind)
    results = []
    (0..MAX_OFFSET).each do |offset|
      count = [page_size, limit - results.size].min
      batch = fetch(kind, query, market, count, offset)
      results.concat(batch)
      break if batch.size < count || results.size >= limit || kind == :news
    end
    results.first(limit)
  end

  def fetch(kind, query, market, count, offset)
    lang, country = market.to_s.split(/[-_]/)
    response = HTTParty.get(
      "#{BASE_URL}/#{kind}/search",
      query: { q: query, count: count, offset: offset, country: country.presence || "ALL",
               search_lang: lang.presence || "en", ui_lang: market.presence }.compact,
      headers: { "Accept" => "application/json", "X-Subscription-Token" => ENV.fetch("BRAVE_SEARCH_API_KEY") },
      timeout: 20
    )
    raise Error, "Brave Search #{response.code}: #{response.body.to_s[0, 200]}" unless response.success?

    items = kind == :web ? response.parsed_response.dig("web", "results") : response.parsed_response["results"]
    Array(items).map { |r| normalize(r) }
  end

  def normalize(r)
    meta = r["meta_url"] || {}
    {
      id: Digest::SHA1.hexdigest(r["url"].to_s),
      title: r["title"],
      url: r["url"],
      display_url: [meta["hostname"], meta["path"]].compact.join(" ").presence || r["url"],
      description: r["description"],
      published_at: r["page_age"]
    }
  end
end
