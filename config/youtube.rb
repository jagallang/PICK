# YouTube API Configuration
Rails.application.configure do
  config.youtube_api_key = ENV['YOUTUBE_API_KEY'] || 'your_youtube_api_key_here'
  config.youtube_application_name = 'PICK - Educational Channel Recommender'
  config.youtube_application_version = '1.0'
end