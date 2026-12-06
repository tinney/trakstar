module Trakstar
  class Evaluation < Models::Base
    attr_accessor :candidate_id, :stage_id, :stage_name, :opening_id, :opening_name, :interview_id, :interviewer_id, :overall_rating, :created_at, :interviewer_email, :raw_data, :feedback
  end

  class Feedback
    attr_accessor :evaluation_criteria, :rating, :body, :submitted_by_name, :submitted_by_email, :date_submitted, :is_locked
  end

  module Api
    class Evaluations
      EVALUATION_CRITERIA = "Overall Feedback"

      class << self
        def all(candidate_id = nil, interview_id: nil)
          query_params = {}
          query_params[:candidate_id] = candidate_id if candidate_id
          query_params[:interview_id] = interview_id if interview_id

          Http.get_all("/evaluations", query_params: query_params).map do |data|
            set!(Evaluation.new, data)
          end
        end

        # Evaluations carry no "id" of their own, so a single evaluation is
        # addressed by the interview it belongs to.
        def find(candidate_id:, interview_id:)
          all(candidate_id, interview_id: interview_id).first
        end

        def set!(evaluation, data)
          if (overall_feedback = data["feedback"]&.find { |feedback| feedback["evaluation_criteria"] == EVALUATION_CRITERIA })
            interviewer_id = overall_feedback.dig("submitted_by", "id")
            overall_rating = overall_feedback["rating"]
            date_submitted = overall_feedback["date_submitted"]
          elsif data["feedback"]&.any?
            first_feedback = data["feedback"].first
            interviewer_id = first_feedback.dig("submitted_by", "id")
            overall_rating = first_feedback["rating"]
            date_submitted = first_feedback["date_submitted"]
          else
            date_submitted = nil
            interviewer_id = nil
            overall_rating = nil
          end

          evaluation.tap do |evaluation|
            evaluation.raw_data = data
            # Not currently returned by the API, but mapped in case it starts.
            evaluation.api_id = data["id"]
            evaluation.candidate_id = data["candidate_id"]
            evaluation.interview_id = data["interview_id"]
            evaluation.stage_id = data["stage_id"]
            evaluation.stage_name = data["stage_name"]
            evaluation.opening_id = data["opening_id"]
            evaluation.opening_name = data["opening_name"]
            evaluation.created_at = date_submitted
            evaluation.interviewer_id = interviewer_id
            evaluation.overall_rating = overall_rating
            evaluation.interviewer_email = data.dig("feedback", 1, "submitted_by", "email")
            evaluation.feedback = parse_feedback(data["feedback"])
          end
        end

        def parse_feedback(feedback_data)
          (feedback_data || []).map do |fb_data|
            fb = Feedback.new
            fb.evaluation_criteria = fb_data["evaluation_criteria"]
            fb.rating = fb_data["rating"]
            fb.body = fb_data["body"]
            fb.submitted_by_name = fb_data.dig("submitted_by", "name")
            fb.submitted_by_email = fb_data.dig("submitted_by", "email")
            fb.date_submitted = fb_data["date_submitted"]
            fb.is_locked = fb_data["is_locked"]
            fb
          end
        end
      end
    end
  end
end
