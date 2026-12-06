module Trakstar
  # A to-do is a conversation thread attached to a candidate, plus the
  # assignees and whether it has been completed. Note that the documented
  # "To-do object" fields (title, date_due, comments) are not what the API
  # actually returns.
  class Todo < Models::Base
    attr_accessor :candidate_id, :is_done, :is_private, :assigned_to_emails,
      :assigned_to_names, :subject, :body, :sender_email, :sender_name,
      :sent_at, :messages
  end

  class TodoMessage
    attr_accessor :api_id, :subject, :body, :sender_name, :sender_email, :sent_at
  end

  module Api
    class Todos
      class << self
        def all(candidate_id = nil)
          query_params = candidate_id ? {candidate_id: candidate_id} : {}
          Http.get_all("/todos", query_params: query_params).map do |data|
            set!(Todo.new, data)
          end
        end

        def find(api_id)
          data = Http.get("/todos/#{api_id}")
          Todo.new.tap do |todo|
            set!(todo, data)
          end
        end

        def set!(todo, data)
          assigned_to = data["assigned_to"] || []
          messages = build_messages(data["messages"])
          first_message = messages.first

          todo.tap do |todo|
            todo.api_id = data["id"]
            todo.candidate_id = data.dig("candidate", "id")
            todo.is_done = data["is_done"]
            todo.is_private = data["is_private"]
            todo.assigned_to_emails = assigned_to.map { |user| user["email"] }
            todo.assigned_to_names = assigned_to.map { |user| user["name"] }
            todo.messages = messages
            todo.subject = first_message&.subject
            todo.body = first_message&.body
            todo.sender_email = first_message&.sender_email
            todo.sender_name = first_message&.sender_name
            todo.sent_at = first_message&.sent_at
          end
        end

        def build_messages(messages_data)
          (messages_data || []).map do |message_data|
            TodoMessage.new.tap do |message|
              message.api_id = message_data["id"]
              message.subject = message_data["subject"]
              message.body = message_data["body"]
              message.sender_name = message_data.dig("sender", "name")
              message.sender_email = message_data.dig("sender", "email")
              message.sent_at = message_data["date"]
            end
          end
        end
      end
    end
  end
end
