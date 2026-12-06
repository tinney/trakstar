# frozen_string_literal: true

require "test_helper"
require "webmock/minitest"

# The candidate-scoped resources all accept an optional candidate filter.
# Fetching them unfiltered would paginate the whole account (23k candidate
# messages, 4.6k internal notes), so the query building is asserted here
# instead of being recorded into a cassette.
class QueryParamsTest < Minitest::Test
  EMPTY_PAGE = '{"objects":[],"meta":{"total":0,"limit":100,"offset":0}}'

  def setup
    WebMock.enable!
    Trakstar.config(api_token: "test-token")
  end

  def teardown
    WebMock.reset!
  end

  def stub_list(resource)
    stub_request(:get, /#{Regexp.escape("api.recruiterbox.com/v2/#{resource}/")}/)
      .to_return(status: 200, body: EMPTY_PAGE)
  end

  def test_notes_omit_the_candidate_filter_when_not_given
    stub_list("internal_notes")

    Trakstar.notes

    assert_requested :get, "https://api.recruiterbox.com/v2/internal_notes/?limit=100&offset=0&"
  end

  def test_notes_send_the_candidate_filter_when_given
    stub_list("internal_notes")

    Trakstar.notes(123)

    assert_requested :get, "https://api.recruiterbox.com/v2/internal_notes/?limit=100&offset=0&candidate_id=123"
  end

  def test_messages_omit_the_candidate_filter_when_not_given
    stub_list("candidate_messages")

    Trakstar.messages

    assert_requested :get, "https://api.recruiterbox.com/v2/candidate_messages/?limit=100&offset=0&"
  end

  def test_messages_send_the_candidate_filter_when_given
    stub_list("candidate_messages")

    Trakstar.messages(123)

    assert_requested :get, "https://api.recruiterbox.com/v2/candidate_messages/?limit=100&offset=0&candidate_id=123"
  end

  def test_todos_omit_the_candidate_filter_when_not_given
    stub_list("todos")

    Trakstar.todos

    assert_requested :get, "https://api.recruiterbox.com/v2/todos/?limit=100&offset=0&"
  end

  def test_todos_send_the_candidate_filter_when_given
    stub_list("todos")

    Trakstar.todos(123)

    assert_requested :get, "https://api.recruiterbox.com/v2/todos/?limit=100&offset=0&candidate_id=123"
  end

  def test_evaluations_omit_both_filters_when_not_given
    stub_list("evaluations")

    Trakstar.evaluations

    assert_requested :get, "https://api.recruiterbox.com/v2/evaluations/?limit=100&offset=0&"
  end

  def test_evaluations_send_the_candidate_filter_when_given
    stub_list("evaluations")

    Trakstar.evaluations(123)

    assert_requested :get, "https://api.recruiterbox.com/v2/evaluations/?limit=100&offset=0&candidate_id=123"
  end

  def test_evaluations_send_the_interview_filter_when_given
    stub_list("evaluations")

    Trakstar.evaluations(interview_id: 456)

    assert_requested :get, "https://api.recruiterbox.com/v2/evaluations/?limit=100&offset=0&interview_id=456"
  end

  def test_evaluation_filters_by_both_candidate_and_interview
    stub_list("evaluations")

    assert_nil Trakstar.evaluation(candidate_id: 123, interview_id: 456)

    assert_requested :get, "https://api.recruiterbox.com/v2/evaluations/?limit=100&offset=0&candidate_id=123&interview_id=456"
  end
end
