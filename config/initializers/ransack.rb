# ActiveAdmin's filters use Ransack, which (since 4.0) requires an explicit
# allowlist of searchable attributes and associations. Ransack is only used by
# the admin UI here, so allow everything except credential-like columns.
ActiveSupport.on_load(:active_record) do
  def self.ransackable_attributes(_auth_object = nil)
    column_names.grep_v(/password|token|secret|salt|encrypted|otp/)
  end

  def self.ransackable_associations(_auth_object = nil)
    reflect_on_all_associations.map { |a| a.name.to_s }
  end
end
