# YouTube view counts exceed the 32-bit integer range.
class WidenYoutubeVideoCounts < ActiveRecord::Migration[8.0]
  def up
    change_column :youtube_videos, :view_count, :bigint
    change_column :youtube_videos, :favorite_count, :bigint
  end

  def down
    change_column :youtube_videos, :view_count, :integer
    change_column :youtube_videos, :favorite_count, :integer
  end
end
