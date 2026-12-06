# frozen_string_literal: true

require "test_helper"
require "webmock/minitest"

class HttpTest < Minitest::Test
  def setup
    WebMock.enable!
    Trakstar.config(api_token: "test-token")
  end

  def teardown
    WebMock.reset!
  end

  # POST /openings is documented to answer 201 with an empty body, which
  # JSON.parse would reject.
  def test_post_tolerates_an_empty_success_body
    stub_request(:post, "https://api.recruiterbox.com/v2/openings/")
      .to_return(status: 201, body: "")

    assert_equal({}, Trakstar::Http.post("/openings/", {title: "Engineer"}))
  end

  def test_post_tolerates_a_whitespace_only_success_body
    stub_request(:post, "https://api.recruiterbox.com/v2/openings/")
      .to_return(status: 201, body: "\n")

    assert_equal({}, Trakstar::Http.post("/openings/", {title: "Engineer"}))
  end

  def test_post_still_parses_a_json_success_body
    stub_request(:post, "https://api.recruiterbox.com/v2/openings/")
      .to_return(status: 201, body: '{"id":1,"title":"Engineer"}')

    assert_equal({"id" => 1, "title" => "Engineer"}, Trakstar::Http.post("/openings/", {}))
  end

  def test_post_raises_on_a_non_201_response
    stub_request(:post, "https://api.recruiterbox.com/v2/openings/")
      .to_return(status: 400, body: '{"title":"This field is required"}')

    error = assert_raises(Trakstar::Error) do
      Trakstar::Http.post("/openings/", {})
    end

    assert_equal 'Error creating /openings/: {"title":"This field is required"}', error.message
  end

  def page(objects, total)
    {objects: objects, meta: {total: total, limit: 100, offset: 0}}.to_json
  end

  def test_get_all_stops_on_a_short_page
    stub_request(:get, "https://api.recruiterbox.com/v2/reviews/?limit=100&offset=0&")
      .to_return(status: 200, body: page([{"id" => 1}, {"id" => 2}], 2))

    assert_equal 2, Trakstar::Http.get_all("/reviews").count
  end

  def test_get_all_stops_on_an_empty_page
    stub_request(:get, "https://api.recruiterbox.com/v2/reviews/?limit=100&offset=0&")
      .to_return(status: 200, body: page([], 0))

    assert_empty Trakstar::Http.get_all("/reviews")
  end

  # /reviews reports meta.total as the page size, so trusting it truncated
  # every list at 100 records.
  def test_get_all_keeps_paging_when_total_only_reports_the_page_size
    full_page = Array.new(100) { |i| {"id" => i} }

    stub_request(:get, "https://api.recruiterbox.com/v2/reviews/?limit=100&offset=0&")
      .to_return(status: 200, body: page(full_page, 100))
    stub_request(:get, "https://api.recruiterbox.com/v2/reviews/?limit=100&offset=100&")
      .to_return(status: 200, body: page(full_page, 100))
    stub_request(:get, "https://api.recruiterbox.com/v2/reviews/?limit=100&offset=200&")
      .to_return(status: 200, body: page([{"id" => 999}], 1))

    assert_equal 201, Trakstar::Http.get_all("/reviews").count
    assert_requested :get, "https://api.recruiterbox.com/v2/reviews/?limit=100&offset=200&"
  end

  def test_get_all_still_follows_an_accurate_total
    stub_request(:get, "https://api.recruiterbox.com/v2/candidates/?limit=100&offset=0&")
      .to_return(status: 200, body: page(Array.new(100) { |i| {"id" => i} }, 150))
    stub_request(:get, "https://api.recruiterbox.com/v2/candidates/?limit=100&offset=100&")
      .to_return(status: 200, body: page(Array.new(50) { |i| {"id" => 100 + i} }, 150))

    assert_equal 150, Trakstar::Http.get_all("/candidates").count
  end

  def test_create_opening_builds_an_opening_from_the_response
    stub_request(:post, "https://api.recruiterbox.com/v2/openings/")
      .with(body: '{"title":"Engineer"}')
      .to_return(status: 201, body: '{"id":42,"title":"Engineer","state":"Draft"}')

    opening = Trakstar.create_opening(title: "Engineer")

    assert_equal 42, opening.api_id
    assert_equal "Engineer", opening.title
    assert_equal "Draft", opening.state
  end

  # With an empty response body there is no id to sync against, so attribute
  # reads must not fire a request for /openings/.
  def test_create_opening_with_an_empty_response_does_not_sync
    stub_request(:post, "https://api.recruiterbox.com/v2/openings/")
      .to_return(status: 201, body: "")

    opening = Trakstar.create_opening(title: "Engineer")

    assert_nil opening.api_id
    assert_nil opening.title
    assert_not_requested :get, "https://api.recruiterbox.com/v2/openings/"
  end
end
