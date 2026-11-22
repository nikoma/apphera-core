# Foursquare Places API client (replaces the retired v2 venues API).
# Set FOURSQUARE_SERVICE_KEY (a Places API service key).
module FoursquarePlaces
  BASE_URL = "https://places-api.foursquare.com".freeze
  API_VERSION = "2025-06-17".freeze

  class Error < StandardError; end

  module_function

  # near: a free-text location ("Vienna, AT"), used when lat/lng is unknown.
  def search(query:, ll: nil, near: nil, limit: 50)
    response = HTTParty.get(
      "#{BASE_URL}/places/search",
      query: { query: query, ll: ll, near: (near unless ll), limit: limit }.compact,
      headers: {
        "Authorization" => "Bearer #{ENV.fetch("FOURSQUARE_SERVICE_KEY")}",
        "X-Places-Api-Version" => ENV.fetch("FOURSQUARE_API_VERSION", API_VERSION),
        "Accept" => "application/json"
      },
      timeout: 20
    )
    raise Error, "Foursquare #{response.code}: #{response.body.to_s[0, 200]}" unless response.success?

    Array(response.parsed_response["results"])
  end
end
