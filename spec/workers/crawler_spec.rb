require "rails_helper"

RSpec.describe "crawler workers" do
  let(:org) do
    Organization.create!(name: "Acme Blog", street: "Main 1", city: "Vienna", postalcode: "1010",
                         category_id: Category.create!(name: "Blog").id,
                         country_code_id: CountryCodes.create!(name: "Austria").id,
                         url: "https://blog.example.com")
  end
  let(:rss) do
    <<~XML
      <?xml version="1.0"?><rss version="2.0"><channel><title>T</title><link>https://blog.example.com</link><description>d</description>
      <item><title>Hello</title><link>https://blog.example.com/hello</link><pubDate>Mon, 02 Nov 2026 10:00:00 GMT</pubDate><description>Sum</description></item>
      </channel></rss>
    XML
  end

  it "PostWorker stores the latest post from the feed" do
    allow(HTTParty).to receive(:get).with("https://blog.example.com/feed/").and_return(double(body: rss))
    expect { PostWorker.new.perform(org.id) }.to change(Post, :count).by(1)
    expect(Post.last).to have_attributes(title: "Hello", url: "https://blog.example.com/hello", organization_id: org.id)
  end

  it "PostWorker ignores sites without a feed" do
    allow(HTTParty).to receive(:get).and_return(double(body: "<html>404</html>"))
    expect { PostWorker.new.perform(org.id) }.not_to change(Post, :count)
  end

  it "WebserverDetector records the generator meta tag" do
    allow(URI).to receive(:open).and_return(StringIO.new('<html><head><meta name="generator" content="WordPress 6.8"></head></html>'))
    WebserverDetector.new.perform(org.id)
    expect(OrganizationWebserver.last.server_type).to eq("WordPress 6.8")
  end
end
