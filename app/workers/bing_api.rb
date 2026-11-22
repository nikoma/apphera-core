# Finds an organization's web presence: stores the top search results as
# OrganizationLinks and recognizes review/directory sites as ProviderSlugs.
# (Named after the original Bing integration; searches via WebSearch.)
class BingApi
  include Sidekiq::Job

  CONTENT_PROVIDERS = {
    google_germany: 8, kennstdueinen: 12, tripadvisor: 7, bing: 6, pointoo: 13, qype: 10, golocal: 14, hotels: 15,
    meinestadt: 16, restaurantkritik: 17, wowarstdu: 18, yahoo: 32, urbanspoon: 3, yellowpages: 4, yelp: 5, cars: 19,
    superpages: 20, zillow: 21, resellerrating: 22, kudzu: 23, merchantcircle: 24, insiderpages: 25, zocdoc: 26, zomato: 27
  }.freeze

  # Domains used to recognize an organization's listing on each provider.
  PROVIDER_DOMAINS = {
    kennstdueinen: "kennstdueinen.de", tripadvisor: "tripadvisor.com", pointoo: "pointoo.de", qype: "qype.com",
    golocal: "golocal.com", hotels: "hotels.com", meinestadt: "meinestadt.de", yahoo: "local.yahoo.com",
    restaurantkritik: "restaurant-kritik.de", wowarstdu: "wowarstdu.de", urbanspoon: "urbanspoon.com",
    yellowpages: "yellowpages.com", yelp: "yelp.com", cars: "cars.com", superpages: "superpages.com",
    zillow: "zillow.com", resellerrating: "resellerrating.com", kudzu: "kudzu.com", merchantcircle: "merchantcircle.com",
    insiderpages: "insiderpages.com", zocdoc: "zocdoc.com", zomato: "zomato.com"
  }.freeze

  MARKETS_BY_COUNTRY_CODE = { 228 => "en-US", 103 => "en-IN" }.freeze

  def perform(org_id)
    org = Organization.find(org_id)
    market = MARKETS_BY_COUNTRY_CODE.fetch(org.country_code_id, "de-DE")

    WebSearch.web("#{org.name}, #{org.street}, #{org.city}", market: market).each do |r|
      OrganizationLink.create_with(organization_id: org.id, bing_id: r[:id], bing_display_url: r[:display_url],
                                   description: r[:description], title: r[:title]).find_or_create_by(url: r[:url])

      PROVIDER_DOMAINS.each do |provider, domain|
        next unless r[:url].to_s.include?(domain) && !r[:url].include?("sitemap")

        ProviderSlug.create(organization_id: org.id, content_provider_id: CONTENT_PROVIDERS[provider], slug: r[:url], bad: false)
      end
    end
  end
end
