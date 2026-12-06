# frozen_string_literal: true

require "test_helper"

class TodosTest < Minitest::Test
  TEST_TODO_ID = 407053
  TEST_CANDIDATE_ID = 22325937

  def test_todos_can_be_fetched
    VCR.use_cassette("todos") do
      Trakstar.config(api_token: ENV["TRAKSTAR_API_KEY"])
      todos = Trakstar.todos

      refute_empty todos

      todo = todos.first

      assert_equal TEST_TODO_ID, todo.api_id
      assert_equal TEST_CANDIDATE_ID, todo.candidate_id
      assert_equal true, todo.is_done
      refute_nil todo.subject
      refute_empty todo.assigned_to_emails
      refute_empty todo.messages
    end
  end

  def test_todos_can_be_filtered_by_candidate
    VCR.use_cassette("todos_by_candidate") do
      Trakstar.config(api_token: ENV["TRAKSTAR_API_KEY"])
      todos = Trakstar.todos(TEST_CANDIDATE_ID)

      refute_empty todos
      assert todos.all? { |todo| todo.candidate_id == TEST_CANDIDATE_ID }
    end
  end

  def test_todo_can_be_fetched
    VCR.use_cassette("1_todo") do
      Trakstar.config(api_token: ENV["TRAKSTAR_API_KEY"])
      todo = Trakstar.todo(TEST_TODO_ID)

      assert_equal TEST_TODO_ID, todo.api_id
      assert_equal TEST_CANDIDATE_ID, todo.candidate_id
      refute_empty todo.messages

      message = todo.messages.first
      refute_nil message.body
      refute_nil message.sender_email
    end
  end

  # The documented To-do object (title, date_due, comments) does not match what
  # the API returns, so the mapping is pinned here against a real response.
  def test_set_maps_the_documented_thread_shape
    todo = Trakstar::Api::Todos.set!(Trakstar::Todo.new, {
      "id" => 1,
      "candidate" => {"id" => 2},
      "is_done" => false,
      "is_private" => true,
      "assigned_to" => [{"name" => "Ada", "email" => "ada@example.com"}],
      "messages" => [
        {"id" => 10, "subject" => "Follow up", "body" => "Ping them", "sender" => {"name" => "Grace", "email" => "grace@example.com"}, "date" => 1483308642}
      ]
    })

    assert_equal 1, todo.api_id
    assert_equal 2, todo.candidate_id
    assert_equal false, todo.is_done
    assert_equal true, todo.is_private
    assert_equal ["ada@example.com"], todo.assigned_to_emails
    assert_equal ["Ada"], todo.assigned_to_names
    assert_equal "Follow up", todo.subject
    assert_equal "Ping them", todo.body
    assert_equal "grace@example.com", todo.sender_email
    assert_equal 1483308642, todo.sent_at
    assert_equal 10, todo.messages.first.api_id
  end

  def test_set_tolerates_a_thread_with_no_messages
    todo = Trakstar::Api::Todos.set!(Trakstar::Todo.new, {"id" => 1})

    assert_equal 1, todo.api_id
    assert_empty todo.messages
    assert_empty todo.assigned_to_emails
    assert_nil todo.subject
  end
end
