# frozen_string_literal: true

require "test_helper"

class ReviewsTest < Minitest::Test
  TEST_REVIEW_ID = 883256
  TEST_CANDIDATE_ID = 21812924

  def test_reviews_can_be_fetched_for_a_candidate
    VCR.use_cassette("reviews") do
      Trakstar.config(api_token: ENV["TRAKSTAR_API_KEY"])
      reviews = Trakstar.reviews(TEST_CANDIDATE_ID)

      refute_empty reviews

      review = reviews.first
      assert_equal TEST_CANDIDATE_ID, review.candidate_id
      refute_nil review.api_id
    end
  end

  def test_review_can_be_fetched
    VCR.use_cassette("1_review") do
      Trakstar.config(api_token: ENV["TRAKSTAR_API_KEY"])
      review = Trakstar.review(TEST_REVIEW_ID)

      assert_equal TEST_REVIEW_ID, review.api_id
      assert_equal TEST_CANDIDATE_ID, review.candidate_id
      refute_empty review.submitted_reviews

      submitted = review.submitted_reviews.first
      assert_equal 2, submitted.rating
      refute_nil submitted.feedback_text
      refute_nil submitted.submitted_by_email
    end
  end

  # Regression test for the NoMethodError that made Trakstar.reviews unusable:
  # set! assigned review.feedback, but Review declared no such accessor.
  def test_set_does_not_raise_and_maps_submitted_reviews
    review = Trakstar::Api::Reviews.set!(Trakstar::Review.new, {
      "id" => 7,
      "candidate" => {"id" => 42},
      "reviewers" => [{"name" => "Ada", "email" => "ada@example.com"}],
      "requested_by" => {"name" => "Grace", "email" => "grace@example.com"},
      "comments" => [{"sender" => {"email" => "ada@example.com"}, "message" => "Looks good"}],
      "date_created" => 1483308642,
      "submitted_reviews" => [
        {
          "feedback_text" => "Strong hire",
          "rating" => 2,
          "submitted_by" => {"id" => 9, "name" => "Ada", "email" => "ada@example.com"},
          "date_created" => 1483308642,
          "date_modified" => 1483308700
        }
      ]
    })

    assert_equal 7, review.api_id
    assert_equal 42, review.candidate_id
    assert_equal "ada@example.com", review.reviewer_email
    assert_equal ["ada@example.com"], review.reviewer_emails
    assert_equal "grace@example.com", review.requested_by_email
    assert_equal "Looks good", review.comment
    assert_equal 1483308642, review.created_at

    submitted = review.submitted_reviews.first
    assert_equal 2, submitted.rating
    assert_equal "Strong hire", submitted.feedback_text
    assert_equal 9, submitted.submitted_by_id
    assert_equal "Ada", submitted.submitted_by_name
    assert_equal 1483308700, submitted.updated_at
  end

  # The API never returned a "feedback" key; it is kept as an alias for
  # callers written against the 1.3.0 changelog entry.
  def test_feedback_aliases_submitted_reviews
    review = Trakstar::Api::Reviews.set!(Trakstar::Review.new, {
      "id" => 7,
      "submitted_reviews" => [{"rating" => -1, "feedback_text" => "No"}]
    })

    assert_equal review.submitted_reviews, review.feedback
    assert_equal(-1, review.feedback.first.rating)
  end

  def test_set_tolerates_a_review_with_nothing_submitted
    review = Trakstar::Api::Reviews.set!(Trakstar::Review.new, {"id" => 7})

    assert_equal 7, review.api_id
    assert_empty review.submitted_reviews
    assert_empty review.reviewer_emails
    assert_nil review.comment
  end
end
