# Facebook Messenger helpers (Send API / user profile via the Graph API).
# Requires FACEBOOK_PAGE_ACCESS_TOKEN for the Page the bot runs on.
namespace :messenger do
  desc "Send a text (or button template, with BUTTONS='Title:payload,...') to a Messenger user: rake messenger:send[PSID,'Hello']"
  task :send, %i[recipient text] => :environment do |_, args|
    graph = FacebookGraph.api(ENV.fetch("FACEBOOK_PAGE_ACCESS_TOKEN"))
    message =
      if ENV["BUTTONS"].present?
        buttons = ENV["BUTTONS"].split(",").map { |b| title, payload = b.split(":", 2); { type: "postback", title: title, payload: payload || title } }
        { attachment: { type: "template", payload: { template_type: "button", text: args[:text], buttons: buttons } } }
      else
        { text: args[:text] }
      end
    puts graph.put_connections("me", "messages", recipient: { id: args[:recipient] }.to_json,
                                                 message: message.to_json, messaging_type: "RESPONSE").inspect
  end

  desc "Show a Messenger user's profile: rake messenger:profile[PSID]"
  task :profile, %i[psid] => :environment do |_, args|
    graph = FacebookGraph.api(ENV.fetch("FACEBOOK_PAGE_ACCESS_TOKEN"))
    profile = graph.get_object(args[:psid], fields: "first_name,last_name,profile_pic,locale,timezone,gender")
    profile.each { |k, v| puts "#{k}: #{v}" }
  end
end
