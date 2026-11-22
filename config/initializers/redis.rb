# Shared Redis connection for ad-hoc app usage ($redis is referenced by legacy code).
$redis = Redis.new(url: ENV.fetch("REDIS_URL", "redis://localhost:6379/0"))
