class Tweet < ActiveRecord::Base
  # Rows are written by the separate Twitter ingestion service; Rails only reads them.

  # Full-text match on the tweet text (all words must appear). Uses the
  # tweets_body_search_idx GIN index for the default 'simple' config.
  scope :matching, ->(text, config: "simple") {
    where("to_tsvector(?::regconfig, body->>'text') @@ plainto_tsquery(?::regconfig, ?)", config, config, text.to_s)
  }
end
