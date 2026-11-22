# Searches Foursquare around an organization and stores the places as
# FoursquareVenues. As in the original integration, places whose name differs
# from the organization's (the surrounding venues) are linked to it, and the
# organization's own listing is stored unlinked. Tip counts are recorded when the plan returns
# stats; Foursquare no longer exposes checkin/user counts.
class FoursquareWorker
  include Sidekiq::Job

  def perform(org_id)
    org = Organization.find(org_id)
    ll = org.latitude && org.longitude ? "#{org.latitude},#{org.longitude}" : nil
    near = [org.city, org.postalcode].compact.join(" ").presence

    FoursquarePlaces.search(query: org.name, ll: ll, near: near).each do |place|
      own = place["name"].to_s.downcase.include?(org.name.to_s.downcase)
      category = Array(place["categories"]).first || {}
      location = place["location"] || {}

      venue = FoursquareVenue.find_or_initialize_by(foursquare_id: place["fsq_place_id"] || place["fsq_id"])
      venue.update!(
        organization_id: own ? nil : org.id, name: place["name"], phone: place["tel"],
        category: category["name"], top_category: category["short_name"],
        address: location["address"], city: location["locality"], postalcode: location["postcode"],
        state: location["region"], lat: (place["latitude"] || place.dig("geocodes", "main", "latitude")).to_s,
        lng: (place["longitude"] || place.dig("geocodes", "main", "longitude")).to_s
      )

      if (stats = place["stats"])
        FoursquareCount.create!(foursquare_venue_id: venue.id, tip_count: stats["total_tips"])
      end
    end
  end
end
