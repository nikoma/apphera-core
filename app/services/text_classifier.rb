require "classifier-reborn"

# Persistent Bayesian text classifiers (classifier-reborn, Redis-backed).
# Replaces the unmaintained Linnaeus gem. Categories are created on first
# training, so any labels can be used.
#
#   TextClassifier.sentiment.train("positive", "great coffee")
#   TextClassifier.sentiment.classify("lovely place")   # => "positive"
module TextClassifier
  # Each classifier keeps its own Redis database (the backend does not namespace keys).
  DATABASES = { sentiment: 2, behavior: 3 }.freeze

  module_function

  def sentiment = self[:sentiment]
  def behavior = self[:behavior]

  def [](name)
    ClassifierReborn::Bayes.new(auto_categorize: true, backend: ClassifierReborn::BayesRedisBackend.new(url: redis_url(name)))
  end

  def redis_url(name)
    override = ENV["#{name.to_s.upcase}_CLASSIFIER_REDIS_URL"]
    return override if override.present?

    uri = URI.parse(ENV.fetch("REDIS_URL", "redis://localhost:6379/0"))
    uri.path = "/#{DATABASES.fetch(name)}"
    uri.to_s
  end

  # classify returns nil until something has been trained.
  def classify(classifier, text)
    classifier.categories.empty? ? nil : classifier.classify(text.to_s).to_s.downcase
  end
end
