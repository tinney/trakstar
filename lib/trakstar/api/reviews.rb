module Trakstar
  class Review < Models::Base
    attr_accessor :candidate_id, :reviewer_email, :reviewer_emails, :comment,
      :created_at, :is_private, :requested_by_email, :submitted_reviews

    # The API has never returned a "feedback" key on reviews; the submitted
    # review bodies live under "submitted_reviews". Kept as an alias so callers
    # written against the 1.3.0 "feedback on reviews" change keep working.
    def feedback
      submitted_reviews
    end

    def feedback=(value)
      self.submitted_reviews = value
    end
  end

  class SubmittedReview
    attr_accessor :rating, :feedback_text, :submitted_by_id,
      :submitted_by_name, :submitted_by_email, :created_at, :updated_at
  end

  module Api
    class Reviews
      class << self
        def all(candidate_id = nil)
          query_params = candidate_id ? {candidate_id: candidate_id} : {}
          Http.get_all("/reviews", query_params: query_params).map do |data|
            set!(Review.new, data)
          end
        end

        def find(api_id)
          data = Http.get("/reviews/#{api_id}")
          Review.new.tap do |review|
            set!(review, data)
          end
        end

        def set!(review, data)
          review.tap do |review|
            review.api_id = data["id"]
            review.candidate_id = data.dig("candidate", "id")
            review.reviewer_email = data.dig("reviewers", 0, "email")
            review.reviewer_emails = (data["reviewers"] || []).map { |r| r["email"] }
            review.comment = data.dig("comments", 0, "message")
            review.created_at = data["date_created"]
            review.is_private = data["is_private"]
            review.requested_by_email = data.dig("requested_by", "email")
            review.submitted_reviews = build_submitted_reviews(data["submitted_reviews"])
          end
        end

        def build_submitted_reviews(submitted_reviews_data)
          (submitted_reviews_data || []).map do |data|
            SubmittedReview.new.tap do |submitted_review|
              submitted_review.rating = data["rating"]
              submitted_review.feedback_text = data["feedback_text"]
              submitted_review.submitted_by_id = data.dig("submitted_by", "id")
              submitted_review.submitted_by_name = data.dig("submitted_by", "name")
              submitted_review.submitted_by_email = data.dig("submitted_by", "email")
              submitted_review.created_at = data["date_created"]
              submitted_review.updated_at = data["date_modified"]
            end
          end
        end
      end
    end
  end
end
