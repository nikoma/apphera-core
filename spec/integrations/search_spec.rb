require "rails_helper"

RSpec.describe "Web search integrations (Brave Search)", :integration do
  let(:category) { Category.create!(name: "Cafe") }
  let(:country) { CountryCodes.create!(name: "Austria") }
  let(:org) do
    Organization.create!(name: "Cafe Central", street: "Herrengasse 14", city: "Vienna", postalcode: "1010",
                         category_id: category.id, country_code_id: country.id)
  end

  def brave_result(i, url = "https://example#{i}.com/page")
    { "title" => "Result #{i}", "url" => url, "description" => "desc #{i}",
      "meta_url" => { "hostname" => URI(url).host, "path" => "› page" }, "page_age" => "2026-11-01T00:00:00" }
  end

  def stub_web(offset, results)
    stub_request(:get, "https://api.search.brave.com/res/v1/web/search")
      .with(query: hash_including("offset" => offset.to_s), headers: { "X-Subscription-Token" => "brave-key" })
      .to_return(headers: { "Content-Type" => "application/json" }, body: { web: { results: results } }.to_json)
  end

  it "BingKeywords stores up to 50 ranked results, paging through Brave" do
    market = Market.create!(name: "de-DE")
    keyword = Keyword.create!(name: "kaffee")
    stub_web(0, (1..20).map { brave_result(_1) })
    stub_web(1, (21..40).map { brave_result(_1) })
    stub_web(2, (41..50).map { brave_result(_1) })

    BingKeywords.new.perform(keyword.id, "de-DE")

    ranking = Ranking.last
    expect(ranking).to have_attributes(keyword_id: keyword.id, market_id: market.id)
    expect(ranking.ranks["results"].size).to eq(50)
    expect(ranking.ranks["results"].first).to include("ranking" => 1, "title" => "Result 1", "link" => "https://example1.com/page")
    expect(a_request(:get, %r{brave.com/res/v1/web/search}).with(query: hash_including("country" => "DE", "search_lang" => "de", "q" => "kaffee"))).to have_been_made.times(3)
  end

  it "BingApi stores organization links and recognizes review sites" do
    stub_web(0, [brave_result(1, "https://www.yelp.com/biz/cafe-central-wien"), brave_result(2, "https://cafecentral.wien/")])

    BingApi.new.perform(org.id)

    expect(org.organization_links.pluck(:url)).to contain_exactly("https://www.yelp.com/biz/cafe-central-wien", "https://cafecentral.wien/")
    expect(org.provider_slugs.pluck(:content_provider_id, :slug)).to eq([[5, "https://www.yelp.com/biz/cafe-central-wien"]])
  end

  it "BingNewsWorker stores news results" do
    Market.create!(name: "en-US")
    keyword = Keyword.create!(name: "coffee")
    stub_request(:get, "https://api.search.brave.com/res/v1/news/search").with(query: hash_including("q" => "coffee"))
      .to_return(headers: { "Content-Type" => "application/json" }, body: { results: [brave_result(1)] }.to_json)

    BingNewsWorker.new.perform(keyword.id, "en-US")

    expect(NewsItem.last.body["results"].first).to include("title" => "Result 1", "published_at" => "2026-11-01T00:00:00")
  end

  it "CompSearch links nearby competitors in the same category" do
    org.update_columns(latitude: 48.2104, longitude: 16.3654)
    near = Organization.create!(name: "Cafe Landtmann", street: "Ring 4", city: "Vienna", postalcode: "1010",
                                category_id: category.id, country_code_id: country.id)
    near.update_columns(latitude: 48.2114, longitude: 16.3610)
    far = Organization.create!(name: "Far Cafe", street: "X", city: "Graz", postalcode: "8010",
                               category_id: category.id, country_code_id: country.id)
    far.update_columns(latitude: 47.07, longitude: 15.43)

    CompSearch.new.perform(org.id)

    expect(org.reload.organizations).to eq([near])
    expect(BingApi.jobs.map { _1["args"] }).to eq([[near.id]])
  end
end
