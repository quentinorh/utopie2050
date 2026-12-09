Bugsnag.configure do |config|
  # The API key is read from ENV["BUGSNAG_API_KEY"] by the gem itself.
  # Only production reports errors: test and development runs stay local.
  config.enabled_release_stages = %w[production]
end
