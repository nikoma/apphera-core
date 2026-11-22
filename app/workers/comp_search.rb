# Links an organization to up to 20 nearby organizations in the same category
# (competitors) and discovers web presence for competitors that lack it.
class CompSearch
  include Sidekiq::Job

  def perform(org_id)
    org = Organization.find(org_id)
    return unless org.geocoded?

    Organization.where(category_id: org.category_id).where.not(id: org.id)
                .near([org.latitude, org.longitude], 40, order: "distance").limit(20).each do |competitor|
      org.organizations << competitor unless org.organizations.include?(competitor)
      BingApi.perform_async(competitor.id) if competitor.provider_slugs.none?
    end
  end
end
