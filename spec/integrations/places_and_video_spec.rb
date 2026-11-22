require "rails_helper"

RSpec.describe "Foursquare, YouTube, Instagram and Yelp integrations", :integration do
  let(:org) do
    Organization.create!(name: "Cafe Central", street: "Herrengasse 14", city: "Vienna", postalcode: "1010",
                         category_id: Category.create!(name: "Cafe").id, country_code_id: CountryCodes.create!(name: "AT").id)
  end

  it "FoursquareWorker searches the Places API and stores venues" do
    org.update_columns(latitude: 48.21, longitude: 16.36)
    places = [
      { "fsq_place_id" => "abc", "name" => "Cafe Central", "tel" => "+43 1", "latitude" => 48.21, "longitude" => 16.36,
        "categories" => [{ "name" => "Café", "short_name" => "Café" }],
        "location" => { "address" => "Herrengasse 14", "locality" => "Wien", "postcode" => "1010", "region" => "Wien" },
        "stats" => { "total_tips" => 42 } },
      { "fsq_place_id" => "def", "name" => "Demel", "categories" => [], "location" => {}, "latitude" => 48.2, "longitude" => 16.3 }
    ]
    stub = stub_request(:get, "https://places-api.foursquare.com/places/search")
      .with(query: hash_including("ll" => "48.21,16.36", "query" => "Cafe Central"),
            headers: { "Authorization" => "Bearer fsq-key", "X-Places-Api-Version" => "2025-06-17" })
      .to_return(headers: { "Content-Type" => "application/json" }, body: { results: places }.to_json)

    FoursquareWorker.new.perform(org.id)

    expect(stub).to have_been_requested
    own = FoursquareVenue.find_by(foursquare_id: "abc")
    expect(own).to have_attributes(name: "Cafe Central", city: "Wien", phone: "+43 1", category: "Café", organization_id: nil)
    expect(FoursquareVenue.find_by(foursquare_id: "def").organization_id).to eq(org.id)
    expect(FoursquareCount.find_by(foursquare_venue_id: own.id).tip_count).to eq(42)
  end

  it "YoutubeSearchWorker stores videos from the Data API v3" do
    keyword = Keyword.create!(name: "latte art")
    stub_request(:get, %r{youtube.googleapis.com/youtube/v3/search})
      .with(query: hash_including("q" => "latte art", "key" => "yt-key", "type" => "video"))
      .to_return(headers: { "Content-Type" => "application/json" },
                 body: { items: [{ id: { kind: "youtube#video", videoId: "vid1" } }] }.to_json)
    stub_request(:get, %r{youtube.googleapis.com/youtube/v3/videos})
      .with(query: hash_including("id" => "vid1"))
      .to_return(headers: { "Content-Type" => "application/json" }, body: {
        items: [{ id: "vid1",
                  snippet: { title: "Latte", description: "d", publishedAt: "2026-10-01T10:00:00Z", categoryId: "26",
                             tags: %w[coffee], thumbnails: { default: { url: "https://i.ytimg.com/1.jpg" } } },
                  contentDetails: { duration: "PT4M13S", definition: "hd" },
                  statistics: { viewCount: "3000000000", favoriteCount: "0" },
                  status: { embeddable: true }, player: { embedHtml: "<iframe></iframe>" } }]
      }.to_json)

    YoutubeSearchWorker.new.perform(keyword.id)

    video = YoutubeVideo.last
    expect(video).to have_attributes(video_id: "vid1", title: "Latte", duration: 253, view_count: 3_000_000_000,
                                     widescreen: true, noembed: false, position: 1, keywords: ["coffee"],
                                     player_url: "https://www.youtube.com/watch?v=vid1")
  end

  it "InstagramSearchWorker collects hashtag media via the Graph API" do
    keyword = Keyword.create!(name: "Latte Art")
    stub_request(:get, %r{graph.facebook.com/v26.0/ig_hashtag_search})
      .with(query: hash_including("q" => "latteart", "user_id" => "17841400000", "access_token" => "ig-token"))
      .to_return(body: { data: [{ id: "h1" }] }.to_json)
    stub_request(:get, %r{graph.facebook.com/v26.0/h1/recent_media})
      .to_return(body: { data: [{ id: "m1", caption: "foam", permalink: "https://instagram.com/p/1" }] }.to_json)

    InstagramSearchWorker.new.perform(keyword.id)

    expect(InstagramItem.last.body).to include("id" => "m1", "caption" => "foam")
  end

  describe "Yelp API", type: :request do
    let!(:partner) { ApiPartner.create!(name: "P") }

    it "searches businesses on Yelp Fusion" do
      stub_request(:get, "https://api.yelp.com/v3/businesses/search")
        .with(query: hash_including("term" => "reiki", "location" => "los angeles"), headers: { "Authorization" => "Bearer yelp-key" })
        .to_return(headers: { "Content-Type" => "application/json" }, body: { businesses: [{ name: "Reiki LA" }] }.to_json)

      get "/api/v1/yelp", params: { term: "reiki", location: "los angeles", token: partner.token }
      expect(JSON.parse(response.body)["businesses"].first["name"]).to eq("Reiki LA")
    end
  end
end
