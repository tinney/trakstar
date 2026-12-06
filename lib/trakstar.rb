# frozen_string_literal: true

require_relative "trakstar/version"
require_relative "trakstar/config"
require_relative "trakstar/http"
require_relative "trakstar/model"
require_relative "trakstar/retries_and_backs_off"
require_relative "trakstar/api/openings"
require_relative "trakstar/api/candidates"
require_relative "trakstar/api/interviews"
require_relative "trakstar/api/reviews"
require_relative "trakstar/api/evaluations"
require_relative "trakstar/api/messages"
require_relative "trakstar/api/notes"
require_relative "trakstar/api/todos"

module Trakstar
  class Error < StandardError; end

  def self.config(**attrs)
    (@config ||= Config.new).tap do |config|
      config.set(**attrs)
    end
  end

  def self.retries_and_backs_off(&block)
    @retries_and_backs_off ||= RetriesAndBacksOff.new(max_retries: config.max_retry_attempts, time_between_failed_requests: config.time_between_failed_requests)
    @retries_and_backs_off.call(&block)
  end

  def self.openings
    Api::Openings.all
  end

  def self.opening(id)
    Api::Openings.find(id)
  end

  def self.candidates(**params)
    Api::Candidates.all(**params)
  end

  def self.candidate(id)
    Api::Candidates.find(id)
  end

  def self.interviews(candidate_id = nil)
    Api::Interviews.all(candidate_id)
  end

  def self.interview(id)
    Api::Interviews.find(id)
  end

  def self.reviews(candidate_id = nil)
    Api::Reviews.all(candidate_id)
  end

  def self.review(id)
    Api::Reviews.find(id)
  end

  def self.evaluations(candidate_id = nil, interview_id: nil)
    Api::Evaluations.all(candidate_id, interview_id: interview_id)
  end

  def self.evaluation(candidate_id:, interview_id:)
    Api::Evaluations.find(candidate_id: candidate_id, interview_id: interview_id)
  end

  def self.messages(candidate_id = nil)
    Api::Messages.all(candidate_id)
  end

  # Returns every message in the conversation thread, not a single Message.
  def self.message(id)
    Api::Messages.find(id)
  end

  def self.notes(candidate_id = nil)
    Api::Notes.all(candidate_id)
  end

  def self.note(id)
    Api::Notes.find(id)
  end

  def self.todos(candidate_id = nil)
    Api::Todos.all(candidate_id)
  end

  def self.todo(id)
    Api::Todos.find(id)
  end

  def self.create_opening(attributes)
    Api::Openings.create(attributes)
  end

  def self.create_candidate(attributes)
    Api::Candidates.create(attributes)
  end

  def self.update_candidate(api_id, attributes)
    Api::Candidates.update(api_id, attributes)
  end

  def self.delete_candidate(api_id)
    Api::Candidates.delete(api_id)
  end
end
