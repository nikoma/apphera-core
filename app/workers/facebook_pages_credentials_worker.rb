# Stores Page access tokens for every Page the given user token manages.
class FacebookPagesCredentialsWorker
  include Sidekiq::Job

  def perform(account_id, user_access_token, c_user_id)
    account = Account.find(account_id)
    users = account.facebook_credentials.where(c_user_id: c_user_id)
    pages = FacebookGraph.api(user_access_token).get_connections("me", "accounts", fields: "id,name,category,access_token,tasks")

    pages.each do |p|
      credential = FacebookPageCredential.find_or_initialize_by(fb_id: p["id"])
      credential.assign_attributes(name: p["name"], category: p["category"], account_id: account.id,
                                   perms: p["tasks"] || [], c_user_id: c_user_id, access_token: p["access_token"])
      credential.save!
      users.each { |u| credential.facebook_credentials << u unless credential.facebook_credentials.include?(u) }
    end
  end
end
