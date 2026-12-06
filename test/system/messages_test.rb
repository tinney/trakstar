# frozen_string_literal: true

require "test_helper"

class MessagesTest < Minitest::Test
  TEST_THREAD_ID = 87508755
  TEST_CANDIDATE_ID = 72698444

  def test_messages_can_be_fetched_for_a_candidate
    VCR.use_cassette("candidate_messages") do
      Trakstar.config(api_token: ENV["TRAKSTAR_API_KEY"])
      messages = Trakstar.messages(TEST_CANDIDATE_ID)

      refute_empty messages

      message = messages.first
      assert_equal TEST_CANDIDATE_ID, message.candidate_id
      refute_nil message.api_id
      refute_nil message.subject
      refute_nil message.sender_email
    end
  end

  # Trakstar.message returns every message in the thread, because the API
  # resource is a conversation rather than a single message.
  def test_message_returns_the_whole_thread
    VCR.use_cassette("1_candidate_message") do
      Trakstar.config(api_token: ENV["TRAKSTAR_API_KEY"])
      messages = Trakstar.message(TEST_THREAD_ID)

      assert_kind_of Array, messages
      refute_empty messages

      assert messages.all? { |message| message.api_id == TEST_THREAD_ID }
      refute_nil messages.first.body
    end
  end

  def test_create_messages_tolerates_a_thread_with_no_messages
    assert_empty Trakstar::Api::Messages.create_messages({"id" => 1})
  end

  def test_create_messages_maps_every_message_in_the_thread
    messages = Trakstar::Api::Messages.create_messages({
      "id" => 5,
      "candidate" => {"id" => 2},
      "is_private" => false,
      "messages" => [
        {"id" => 10, "subject" => "Hello", "body" => "Hi there", "sender" => {"name" => "Ada", "email" => "ada@example.com"}, "date" => 1483308642},
        {"id" => 11, "subject" => "Re: Hello", "body" => "Thanks", "sender" => {"name" => "Grace", "email" => "grace@example.com"}, "date" => 1483308700}
      ]
    })

    assert_equal 2, messages.count
    assert_equal [5, 5], messages.map(&:api_id)
    assert_equal ["Hello", "Re: Hello"], messages.map(&:subject)
    assert_equal ["ada@example.com", "grace@example.com"], messages.map(&:sender_email)
    assert_equal "Thanks", messages.last.body
    assert_equal 1483308642, messages.first.created_at
  end
end
