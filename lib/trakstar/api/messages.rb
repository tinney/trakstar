module Trakstar
  class Message < Models::Base
    attr_accessor :candidate_id, :sender_email, :sender_name, :created_at,
      :subject, :body, :is_private
  end

  module Api
    class Messages
      class << self
        def all(candidate_id = nil)
          query_params = candidate_id ? {candidate_id: candidate_id} : {}
          Http.get_all("/candidate_messages", query_params: query_params).map do |data|
            create_messages(data)
          end.flatten
        end

        # The API resource is a conversation thread, so this returns every
        # message in the thread rather than a single Message.
        def find(api_id)
          create_messages(Http.get("/candidate_messages/#{api_id}"))
        end

        def create_messages(data)
          (data["messages"] || []).map do |message_data|
            Message.new.tap do |message|
              message.api_id = data["id"]
              message.candidate_id = data.dig("candidate", "id")
              message.is_private = data["is_private"]
              message.sender_email = message_data.dig("sender", "email")
              message.sender_name = message_data.dig("sender", "name")
              message.created_at = message_data["date"]
              message.subject = message_data["subject"]
              message.body = message_data["body"]
            end
          end
        end
      end
    end
  end
end
