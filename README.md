# Trakstar

Welcome to your new gem! In this directory, you'll find the files you need to be able to package up your Ruby library into a gem. Put your Ruby code in the file `lib/trakstar`. To experiment with that code, run `bin/console` for an interactive prompt.

## Installation

Add this line to your application's Gemfile:

```ruby
gem 'trakstar'
```

And then execute:

    $ bundle install

Or install it yourself as:

    $ gem install trakstar

## Usage

```
      Trakstar.config(
        api_token: api_key,
        time_between_failed_requests: 60, # default 60 is used
        max_retry_attemps: 5 # default is 3, this is how many retries after a failed atempt
      )

      Trakstar.openings  # query to find all the openings
      Trakstar.candidates  # query to find all the candidates
```

## Debug logging

Set `debug: true` to log every API request — the HTTP method, the full URL, and
the attributes it was called with. By default logs are written to `$stdout`.

```ruby
Trakstar.config(debug: true)

# Provide your own logger to send output elsewhere (e.g. a file or Rails.logger)
Trakstar.config(debug: true, logger: Logger.new("log/trakstar.log"))
```

Example output:

```
D, [...] DEBUG -- : [Trakstar] POST https://api.recruiterbox.com/v2/candidates/ attributes={:first_name=>"John"}
```

## Running Test

In order to run the test suite run the `rake test` command

# Rate limit

100 requests per minute. Rate limits are inplace to sleep for .6 seconds if a multiple requests are made within a single second

# API

## Openings

```ruby
# Get all openings
Trakstar.openings

# Get a specific opening by ID
Trakstar.opening(id)

# Create a new opening (only :title is required)
Trakstar.create_opening(
  title: 'Senior Software Consultant',
  description: 'Consulting work',
  team: 'Delivery',
  position_type: 'full_time', # contract, full_time, or part_time
  is_remote_allowed: true,
  is_private: false,
  application_email: 'jobs@example.com',
  location: {city: 'Columbus', state: 'OH', zipcode: '43004', country: 'USA'}
)
```

Notes on `create_opening`:

- The create endpoint names the remote flag `is_allowed_remote`, while reads
  return `is_remote_allowed`. Either spelling is accepted and translated.
- `stages`, `application_form_fields`, `additional_fields` and `tags` are not
  writable and are ignored.
- The API may answer with an empty body, in which case the returned `Opening`
  has no `api_id` and its attributes are `nil`.

Opening objects expose fields from the Trakstar Hire Opening Object, including:

- `api_id`, `title`, `description`, `team`, `state`
- `position_type`, `is_remote_allowed`
- `location` (string or object depending on API response)
- `location_city`, `location_state`, `location_zipcode`, `location_country`
- `private`, `is_private`
- `hosted_url`, `application_email`, `is_archived`
- `created_at`, `updated_at`, `close_date`
- `tags`

Nested opening data:

- `stages`: array of stage objects (`api_id`, `name`, `type`, `is_prospecting`, `position`)
- `application_form_fields`: array of application form field objects (`name`, `display_name`, `type`, `choices`, `is_required`, `is_disabled`, `position`)
- `additional_fields`: array of additional field objects (`name`, `value`, `is_private`)

Example:

```ruby
opening = Trakstar.opening(678305)

opening.title
opening.position_type
opening.application_form_fields.first.display_name
opening.stages.first.is_prospecting
```

## Candidates

```ruby
# Get all candidates (supports optional parameters)
Trakstar.candidates(opening_id: 123, status: 'active')

# Get a specific candidate by ID
Trakstar.candidate(api_id)

# Create a new candidate
Trakstar.create_candidate(
  first_name: 'John',
  last_name: 'Doe',
  email: 'john.doe@example.com'
)

# Update an existing candidate
Trakstar.update_candidate(api_id, 
  first_name: 'Jane',
  status: 'hired'
)

# Delete a candidate
Trakstar.delete_candidate(api_id)
```

### Candidate end states

`state` is one of `in_process`, `hired`, `rejected`, `declined_offer`, `onhold`,
`withdrawn`, `spam`, `archived`, `onhold_prospecting`, `did_not_convert`. When a
candidate is moved into an end state, Trakstar records why in `state_metadata`:

```ruby
candidate = Trakstar.candidate(api_id)

candidate.state                          # => "rejected"
candidate.state_metadata["reason"]       # => "Not enough experience"
candidate.state_metadata["explanation"]  # => free-text note, often nil
```

`reason` comes from the account's configurable list (Settings → Reasons for
Candidate decision in Trakstar Hire) and is optional, so both keys can be `nil`.

Note that `state` and `state_metadata` are only returned by the candidate
*detail* endpoint, not the index — reading either one triggers the lazy
per-candidate fetch.

## Interviews

```ruby
# Get all interviews (optionally filter by candidate_id)
Trakstar.interviews
Trakstar.interviews(candidate_id)

# Get a specific interview by ID
Trakstar.interview(id)
```

## Reviews

```ruby
# Get all reviews (optionally filter by candidate_id)
Trakstar.reviews
Trakstar.reviews(candidate_id)

# Get a specific review by ID
Trakstar.review(id)
```

Review objects expose `api_id`, `candidate_id`, `reviewer_email`,
`reviewer_emails`, `requested_by_email`, `comment`, `is_private`, `created_at`,
and `submitted_reviews`.

`submitted_reviews` is an array of the reviews people actually submitted, each
with `rating` (-2 to +2), `feedback_text`, `submitted_by_id`,
`submitted_by_name`, `submitted_by_email`, `created_at`, and `updated_at`:

```ruby
review = Trakstar.review(883256)
review.submitted_reviews.first.rating        # => 2
review.submitted_reviews.first.feedback_text # => "Strong hire"
```

`review.feedback` is kept as an alias for `submitted_reviews`. The API has
never returned a `feedback` key on reviews.

## Evaluations

```ruby
# Get all evaluations (optionally filter by candidate and/or interview)
Trakstar.evaluations
Trakstar.evaluations(candidate_id)
Trakstar.evaluations(candidate_id, interview_id: interview_id)
Trakstar.evaluations(interview_id: interview_id)

# Get a single evaluation
Trakstar.evaluation(candidate_id: candidate_id, interview_id: interview_id)
```

Evaluations carry no ID of their own, so a single evaluation is addressed by
the candidate and the interview it belongs to.

## Messages

```ruby
# Get all messages (optionally filter by candidate_id)
Trakstar.messages
Trakstar.messages(candidate_id)

# Get every message in one conversation thread
Trakstar.message(id)
```

`Trakstar.message(id)` returns an **array** of messages, because the API
resource is a conversation thread rather than a single message. Each `Message`
exposes `api_id` (the thread ID), `candidate_id`, `subject`, `body`,
`sender_email`, `sender_name`, `is_private`, and `created_at`.

## Notes

```ruby
# Get all notes (optionally filter by candidate_id)
Trakstar.notes
Trakstar.notes(candidate_id)

# Get a specific note by ID
Trakstar.note(id)
```

## To-dos

```ruby
# Get all to-dos (optionally filter by candidate_id)
Trakstar.todos
Trakstar.todos(candidate_id)

# Get a specific to-do by ID
Trakstar.todo(id)
```

A to-do is a conversation thread attached to a candidate. Each `Todo` exposes
`api_id`, `candidate_id`, `is_done`, `is_private`, `assigned_to_emails`,
`assigned_to_names`, and the first message's `subject`, `body`, `sender_email`,
`sender_name` and `sent_at`, plus `messages` for the whole thread:

```ruby
todo = Trakstar.todo(407053)
todo.is_done              # => true
todo.assigned_to_emails   # => ["recruiter@example.com"]
todo.messages.first.body
```

Note that the published "To-do object" documentation lists `title`, `date_due`
and `comments`. The API does not return those fields; the shape above is what
it actually sends.

## License

The gem is available as open source under the terms of the [MIT License](https://opensource.org/licenses/MIT).
