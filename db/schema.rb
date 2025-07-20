# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.0].define(version: 2025_07_20_144727) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "allowed_channels", force: :cascade do |t|
    t.bigint "child_id", null: false
    t.bigint "channel_id", null: false
    t.string "channel_youtube_id"
    t.text "reason"
    t.string "added_by_type", null: false
    t.bigint "added_by_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["added_by_type", "added_by_id"], name: "index_allowed_channels_on_added_by"
    t.index ["channel_id"], name: "index_allowed_channels_on_channel_id"
    t.index ["child_id"], name: "index_allowed_channels_on_child_id"
  end

  create_table "blocked_channels", force: :cascade do |t|
    t.bigint "child_id", null: false
    t.bigint "channel_id", null: false
    t.string "channel_youtube_id"
    t.text "reason"
    t.string "blocked_by_type", null: false
    t.bigint "blocked_by_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["blocked_by_type", "blocked_by_id"], name: "index_blocked_channels_on_blocked_by"
    t.index ["channel_id"], name: "index_blocked_channels_on_channel_id"
    t.index ["child_id"], name: "index_blocked_channels_on_child_id"
  end

  create_table "categories", force: :cascade do |t|
    t.string "name"
    t.string "slug"
    t.text "description"
    t.string "icon"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["name"], name: "index_categories_on_name", unique: true
    t.index ["slug"], name: "index_categories_on_slug", unique: true
  end

  create_table "channel_analyses", force: :cascade do |t|
    t.bigint "channel_id", null: false
    t.float "educational_score"
    t.float "safety_score"
    t.float "engagement_score"
    t.string "age_appropriateness"
    t.datetime "last_analyzed_at"
    t.jsonb "analysis_data"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["channel_id"], name: "index_channel_analyses_on_channel_id"
  end

  create_table "channel_categories", force: :cascade do |t|
    t.bigint "channel_id", null: false
    t.bigint "category_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["category_id"], name: "index_channel_categories_on_category_id"
    t.index ["channel_id"], name: "index_channel_categories_on_channel_id"
  end

  create_table "channels", force: :cascade do |t|
    t.string "youtube_channel_id"
    t.string "name"
    t.text "description"
    t.integer "subscriber_count"
    t.integer "video_count"
    t.string "language"
    t.string "thumbnail_url"
    t.integer "status"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "target_age_min"
    t.integer "target_age_max"
    t.text "keywords"
    t.datetime "last_video_at"
    t.index ["youtube_channel_id"], name: "index_channels_on_youtube_channel_id", unique: true
  end

  create_table "children", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "name"
    t.date "birth_date"
    t.integer "gender"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_children_on_user_id"
  end

  create_table "comments", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.bigint "community_post_id", null: false
    t.text "content"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["community_post_id"], name: "index_comments_on_community_post_id"
    t.index ["user_id"], name: "index_comments_on_user_id"
  end

  create_table "community_posts", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "title"
    t.text "content"
    t.integer "post_type"
    t.integer "status"
    t.integer "views_count", default: 0
    t.integer "comments_count", default: 0
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "category"
    t.bigint "channel_id"
    t.index ["channel_id"], name: "index_community_posts_on_channel_id"
    t.index ["user_id"], name: "index_community_posts_on_user_id"
  end

  create_table "reviews", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.bigint "channel_id", null: false
    t.integer "rating"
    t.text "content"
    t.integer "educational_score"
    t.integer "safety_score"
    t.integer "engagement_score"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "recommended"
    t.index ["channel_id"], name: "index_reviews_on_channel_id"
    t.index ["user_id"], name: "index_reviews_on_user_id"
  end

  create_table "users", force: :cascade do |t|
    t.string "email", default: "", null: false
    t.string "encrypted_password", default: "", null: false
    t.string "reset_password_token"
    t.datetime "reset_password_sent_at"
    t.datetime "remember_created_at"
    t.string "name"
    t.integer "role"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["reset_password_token"], name: "index_users_on_reset_password_token", unique: true
  end

  create_table "videos", force: :cascade do |t|
    t.bigint "channel_id", null: false
    t.string "youtube_video_id"
    t.string "title"
    t.text "description"
    t.integer "duration"
    t.integer "view_count"
    t.datetime "published_at"
    t.string "thumbnail_url"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["channel_id"], name: "index_videos_on_channel_id"
    t.index ["youtube_video_id"], name: "index_videos_on_youtube_video_id", unique: true
  end

  create_table "viewing_rules", force: :cascade do |t|
    t.bigint "child_id", null: false
    t.integer "rule_type"
    t.string "content"
    t.integer "action"
    t.integer "priority"
    t.boolean "enabled"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "daily_limit", default: 120
    t.boolean "notifications_enabled", default: true
    t.boolean "strict_mode", default: false
    t.time "allowed_time_start"
    t.time "allowed_time_end"
    t.index ["child_id"], name: "index_viewing_rules_on_child_id"
  end

  create_table "watch_histories", force: :cascade do |t|
    t.bigint "child_id", null: false
    t.string "youtube_video_id"
    t.string "video_title"
    t.string "channel_id"
    t.string "channel_name"
    t.integer "duration"
    t.datetime "watched_at"
    t.string "category"
    t.string "thumbnail_url"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["child_id"], name: "index_watch_histories_on_child_id"
  end

  add_foreign_key "allowed_channels", "channels"
  add_foreign_key "allowed_channels", "children"
  add_foreign_key "blocked_channels", "channels"
  add_foreign_key "blocked_channels", "children"
  add_foreign_key "channel_analyses", "channels"
  add_foreign_key "channel_categories", "categories"
  add_foreign_key "channel_categories", "channels"
  add_foreign_key "children", "users"
  add_foreign_key "comments", "community_posts"
  add_foreign_key "comments", "users"
  add_foreign_key "community_posts", "channels"
  add_foreign_key "community_posts", "users"
  add_foreign_key "reviews", "channels"
  add_foreign_key "reviews", "users"
  add_foreign_key "videos", "channels"
  add_foreign_key "viewing_rules", "children"
  add_foreign_key "watch_histories", "children"
end
