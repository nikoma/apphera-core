
require "nokogiri"
require "open-uri"

class WebserverDetector
  include Sidekiq::Job

  def perform(org_id)
    org = Organization.find org_id
    url = org.url
    page = Nokogiri::HTML(URI.open(url, read_timeout: 15)) rescue nil
    if page
      server_type = page.at('meta[name="generator"]')["content"] rescue nil
      if server_type
        OrganizationWebserver.create!(organization_id: org.id, server_type: server_type)
      end
    end
  end
end
