# Development seed: an admin login for /admin and an API partner for /api/v1.
if Rails.env.development?
  AdminUser.find_or_create_by!(email: "admin@example.com") do |admin|
    admin.password = admin.password_confirmation = "password"
  end

  partner = ApiPartner.find_or_create_by!(name: "Development partner")
  puts "Admin:        admin@example.com / password  (http://localhost:3000/admin)"
  puts "API token:    #{partner.token}"
end
