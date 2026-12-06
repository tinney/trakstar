# frozen_string_literal: true

require "test_helper"

class NotesTest < Minitest::Test
  TEST_NOTE_ID = 87441604
  TEST_CANDIDATE_ID = 72141285

  def test_notes_can_be_fetched_for_a_candidate
    VCR.use_cassette("internal_notes") do
      Trakstar.config(api_token: ENV["TRAKSTAR_API_KEY"])
      notes = Trakstar.notes(TEST_CANDIDATE_ID)

      refute_empty notes

      note = notes.first
      assert_equal TEST_CANDIDATE_ID, note.candidate_id
      refute_nil note.api_id
      refute_nil note.body
      refute_nil note.sender_email
    end
  end

  def test_note_can_be_fetched
    VCR.use_cassette("1_internal_note") do
      Trakstar.config(api_token: ENV["TRAKSTAR_API_KEY"])
      note = Trakstar.note(TEST_NOTE_ID)

      assert_equal TEST_NOTE_ID, note.api_id
      assert_equal TEST_CANDIDATE_ID, note.candidate_id
      refute_nil note.body
    end
  end

  def test_set_tolerates_a_note_with_no_messages_or_recipients
    note = Trakstar::Api::Notes.set!(Trakstar::Note.new, {"id" => 1, "candidate" => {"id" => 2}})

    assert_equal 1, note.api_id
    assert_equal 2, note.candidate_id
    assert_empty note.recipient_emails
    assert_nil note.body
    assert_nil note.sender_email
  end

  def test_set_maps_a_note_thread
    note = Trakstar::Api::Notes.set!(Trakstar::Note.new, {
      "id" => 1,
      "candidate" => {"id" => 2},
      "is_private" => true,
      "recipients" => [{"name" => "Ada", "email" => "ada@example.com"}, {"name" => "Grace", "email" => "grace@example.com"}],
      "messages" => [{"body" => "Worth a call", "date" => 1483308642, "sender" => {"name" => "Ada", "email" => "ada@example.com"}}]
    })

    assert_equal true, note.is_private
    assert_equal ["ada@example.com", "grace@example.com"], note.recipient_emails
    assert_equal "Worth a call", note.body
    assert_equal "ada@example.com", note.sender_email
    assert_equal "Ada", note.sender_name
    assert_equal 1483308642, note.sent_at
  end
end
