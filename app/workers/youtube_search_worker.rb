require "google/apis/youtube_v3"

# Stores YouTube videos matching a keyword (YouTube Data API v3; the GData v2
# API and youtube_it gem it replaces were shut down in 2015).
# Set YOUTUBE_API_KEY.
class YoutubeSearchWorker
  include Sidekiq::Job

  MAX_RESULTS = 50

  def perform(id)
    keyword = Keyword.find(id)
    service = Google::Apis::YoutubeV3::YouTubeService.new
    service.key = ENV["YOUTUBE_API_KEY"].presence || ENV.fetch("YOUTUBE_TOKEN")

    ids = service.list_searches("id", q: keyword.name, type: "video", max_results: MAX_RESULTS).items.map { |i| i.id.video_id }
    return if ids.empty?

    videos = service.list_videos("snippet,contentDetails,statistics,status,player", id: ids.join(",")).items
    videos.sort_by { |v| ids.index(v.id) }.each_with_index do |video, position|
      YoutubeVideo.create!(attributes_for(video, position + 1).merge(keyword_id: keyword.id))
    end
  end

  private

  def attributes_for(video, position)
    snippet = video.snippet
    details = video.content_details
    stats = video.statistics
    {
      video_id: video.id,
      title: snippet.title,
      description: snippet.description,
      published_at: snippet.published_at,
      uploaded_at: snippet.published_at,
      categories: [snippet.category_id].compact,
      keywords: snippet.tags || [],
      thumbnails: snippet.thumbnails.to_h,
      duration: (ActiveSupport::Duration.parse(details.duration).to_i if details&.duration),
      widescreen: details&.definition == "hd",
      safe_search: details&.content_rating&.yt_rating != "ytAgeRestricted",
      noembed: video.status&.embeddable == false,
      html_content: video.player&.embed_html,
      player_url: "https://www.youtube.com/watch?v=#{video.id}",
      view_count: stats&.view_count,
      favorite_count: stats&.favorite_count,
      position: position
    }
  end
end
