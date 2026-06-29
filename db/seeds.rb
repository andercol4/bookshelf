admin_email = ENV.fetch("ADMIN_EMAIL", "admin@bookshelf.com")
admin_password = ENV.fetch("ADMIN_PASSWORD", "password")

user = User.find_or_initialize_by(email_address: admin_email)

if user.new_record?
  user.password = admin_password
  user.password_confirmation = admin_password
  puts "Creating admin: #{admin_email}"
else
  puts "Promoting existing user to admin: #{admin_email}"
end

user.admin = true
user.save!
