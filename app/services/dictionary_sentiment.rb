# Lexicon-based sentiment scoring using the `sentiments` table
# (word, language, value). Used by the sentiments API and FacebookItem.
#
#   DictionarySentiment.new.classify("en", "great coffee, awful service")
#   # => { language: "en", sentiment: 0.25, label: "positive", matched_words: 2,
#   #      positive_words: 1, negative_words: 1 }
class DictionarySentiment
  WORD = /[[:alpha:]][[:alpha:]'-]*/

  def classify(language, text)
    language = language.to_s.first(2).downcase
    words = text.to_s.downcase.scan(WORD)
    values = words.empty? ? {} : Sentiment.where(language: language, word: words.uniq).pluck(:word, :value).to_h
    scores = words.filter_map { |w| values[w] }

    score = scores.empty? ? 0.0 : (scores.sum / scores.size).round(4)
    {
      language: language,
      sentiment: score,
      label: score.positive? ? "positive" : (score.negative? ? "negative" : "neutral"),
      matched_words: scores.size,
      positive_words: scores.count(&:positive?),
      negative_words: scores.count(&:negative?)
    }
  end
end
