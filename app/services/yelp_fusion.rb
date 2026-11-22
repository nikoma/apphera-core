# Yelp Fusion (Yelp Places API) business search. Set YELP_API_KEY.
module YelpFusion
  BASE_URL = "https://api.yelp.com/v3".freeze

  class Error < StandardError; end

  module_function

  def search(term:, location: nil, latitude: nil, longitude: nil, limit: 50, offset: 0, locale: nil)
    response = HTTParty.get(
      "#{BASE_URL}/businesses/search",
      query: { term:, location:, latitude:, longitude:, limit:, offset:, locale: }.compact,
      headers: { "Authorization" => "Bearer #{ENV.fetch("YELP_API_KEY")}", "Accept" => "application/json" },
      timeout: 20
    )
    raise Error, "Yelp #{response.code}: #{response.body.to_s[0, 200]}" unless response.success?

    response.parsed_response
  end
end
