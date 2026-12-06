## [Unreleased]

## [3.0.1] - 2026-12-05

### Fixed
- Populate `Candidate#state_metadata` from the candidate detail endpoint. It exposes the `reason` and `explanation` Trakstar records when a candidate is moved into an end state (rejected, hired, withdrawn, declined_offer). The accessor was already declared but never assigned, so it always returned `nil`.
- Candidate and opening `state` is no longer faked when recording fixtures. It is an enum rather than PII, and running it through `Faker::Address.state` is what left the candidate cassette claiming `"state":"Missouri"`. The free-text `reason`/`explanation` keys stay scrubbed by the default String filter.

## [3.0.0] - 2026-12-05

The gem now covers every documented Trakstar Hire v2 endpoint.

### Breaking changes
- `Trakstar.evaluation` now takes keyword arguments: `Trakstar.evaluation(candidate_id:, interview_id:)`. It previously took a single evaluation id and raised `NoMethodError`, because evaluations carry no id of their own — the API addresses them by candidate and interview.

### Fixed
- Paginated list endpoints silently stopped after the first 100 records when the API reported `meta.total` as the size of the page it had just returned rather than the real total, which `/reviews` does. `Trakstar.reviews` returned 100 of 7054 reviews. Pagination now continues while pages come back full and ends on a short or empty page.
- `Trakstar.reviews` raised `NoMethodError` on every call. `Api::Reviews.set!` assigned `review.feedback`, but `Review` declared no such accessor, so the method had never worked.
- Reviews now expose `submitted_reviews`, an array of `SubmittedReview` (`rating`, `feedback_text`, `submitted_by_id`, `submitted_by_name`, `submitted_by_email`, `created_at`, `updated_at`). The API returns no `feedback` key; `review.feedback` is kept as an alias for `submitted_reviews`.
- Evaluations with no feedback no longer raise; `parse_feedback` tolerates a missing `feedback` array.
- Internal notes with no messages or recipients no longer raise.
- `Http.post` tolerates a success response with an empty body, which `POST /openings` returns.
- Reading an attribute on a model built without an id no longer raises; there is nothing to sync against.

### Added
- To-dos: `Trakstar.todos(candidate_id = nil)` and `Trakstar.todo(id)`. Note that the API returns a candidate conversation thread with `is_done` and `assigned_to`, not the `title`/`date_due`/`comments` fields the docs describe.
- `Trakstar.create_opening(attributes)` for `POST /openings`. Only `title` is required. The create endpoint spells the remote flag `is_allowed_remote` while reads return `is_remote_allowed`; either spelling is accepted.
- Single-record lookups: `Trakstar.review(id)`, `Trakstar.note(id)`, and `Trakstar.message(id)`. `Trakstar.message` returns every message in the conversation thread, because the API resource is a thread rather than a single message.
- The candidate filter is now optional on `Trakstar.messages`, `Trakstar.notes`, and `Trakstar.evaluations`, matching `Trakstar.reviews` and `Trakstar.interviews`.
- `Trakstar.evaluations` accepts an `interview_id:` filter.
- More fields on existing models: evaluation `stage_name`/`opening_name` and per-feedback `submitted_by_name`/`submitted_by_email`/`date_submitted`/`is_locked`; message `body`/`sender_name`/`is_private`; note `sender_name`; review `reviewer_emails`/`requested_by_email`/`is_private`.
- Recorded test fixtures now redact the `Authorization` header.

## [2.4.0] - 2026-07-12
- Add opt-in debug logging via `Trakstar.config(debug: true)`. Logs the HTTP method, URL, and attributes for every API request to a configurable `logger` (defaults to `$stdout`).

## [2.1.4] - 2026-04-04
- Add support for additional Opening object fields, including stage prospecting state, application form fields, and additional fields.

## [1.4.0] - 2025-06-24
- Make candidate_id optional in Reviews API - allows fetching all reviews without filtering by candidate

## [1.3.0] - 2025-06-24
- Adds support for feedback on reviews

## [0.2.0] - 2022-05-19

- Update Console and add more support for endponts.
## [0.1.0] - 2022-01-08

- Initial release