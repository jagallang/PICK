require "test_helper"

class ParentDashboardControllerTest < ActionDispatch::IntegrationTest
  test "should get index" do
    get parent_dashboard_index_url
    assert_response :success
  end

  test "should get child_stats" do
    get parent_dashboard_child_stats_url
    assert_response :success
  end

  test "should get viewing_rules" do
    get parent_dashboard_viewing_rules_url
    assert_response :success
  end

  test "should get allowed_channels" do
    get parent_dashboard_allowed_channels_url
    assert_response :success
  end

  test "should get blocked_channels" do
    get parent_dashboard_blocked_channels_url
    assert_response :success
  end
end
