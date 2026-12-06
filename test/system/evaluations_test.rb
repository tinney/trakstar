# frozen_string_literal: true

require "test_helper"

class EvaluationsTest < Minitest::Test
  def test_evaluations_can_be_fetched_for_a_candidate
    VCR.use_cassette("evaluations") do
      Trakstar.config(api_token: ENV["TRAKSTAR_API_KEY"])
      candidate_id = "67170206"
      evaluations = Trakstar.evaluations(candidate_id)

      assert_equal 3, evaluations.count

      evaluation = evaluations.last

      assert_equal 5205755364, evaluation.candidate_id
      assert_equal 6529083815, evaluation.interview_id
      assert_equal 2745784, evaluation.stage_id
      assert_equal 254644, evaluation.opening_id
      assert_equal 7479148472, evaluation.created_at
      assert_equal 408661, evaluation.interviewer_id
      assert_equal(-1, evaluation.overall_rating)
      assert_equal "isa@stiedemann.example", evaluation.interviewer_email
      assert_equal 11, evaluation.feedback.count
      assert_equal "Overall Feedback", evaluation.feedback.last.evaluation_criteria
      assert_equal(-1, evaluation.feedback.last.rating)
      assert_equal "did not like the candidate", evaluation.feedback.last.body
    end
  end

  # Evaluations carry no id of their own, so a single evaluation is addressed
  # by candidate plus interview.
  def test_evaluation_can_be_fetched_by_interview
    VCR.use_cassette("1_evaluation") do
      Trakstar.config(api_token: ENV["TRAKSTAR_API_KEY"])
      evaluation = Trakstar.evaluation(candidate_id: 72164326, interview_id: 4563377)

      refute_nil evaluation
      assert_equal 72164326, evaluation.candidate_id
      assert_equal 4563377, evaluation.interview_id
      refute_empty evaluation.feedback
      refute_nil evaluation.feedback.first.evaluation_criteria
      refute_nil evaluation.feedback.first.submitted_by_email
    end
  end

  def test_parse_feedback_tolerates_an_evaluation_with_no_feedback
    assert_empty Trakstar::Api::Evaluations.parse_feedback(nil)

    evaluation = Trakstar::Api::Evaluations.set!(Trakstar::Evaluation.new, {"candidate_id" => 1})

    assert_equal 1, evaluation.candidate_id
    assert_empty evaluation.feedback
    assert_nil evaluation.overall_rating
    assert_nil evaluation.created_at
  end
end
