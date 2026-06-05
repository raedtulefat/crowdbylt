# CrowdBylt

CrowdBylt is a mountable Rails engine for community-driven software request intake, voting, admin review, and build workflows.

## Installation

Add the engine to the host application's Gemfile:

```ruby
gem "crowdbylt", git: "https://github.com/raedtulefat/crowdbylt.git", branch: "main"
```

Then install dependencies:

```bash
bundle install
```

Run the installer:

```bash
bin/rails generate crowdbylt:install
```

The installer creates a host initializer, copies the engine migrations, and mounts the engine in `config/routes.rb`.

Run the copied migrations from the host app:

```bash
bin/rails db:migrate
```

If you need a custom mount path or auth method, pass options to the installer:

```bash
bin/rails generate crowdbylt:install \
  --project-name="My Project" \
  --project-url="https://example.com" \
  --mount-path="/community" \
  --current-user-method="current_user" \
  --admin-predicate="user.respond_to?(:admin?) && user.admin?"
```

You can also mount the engine manually:

```ruby
mount Crowdbylt::Engine => "/crowdbylt", as: :crowdbylt
```

## Configuration

Configure the engine through the generated host initializer:

```ruby
Crowdbylt.configure do |config|
  config.project_name = "My Project"
  config.project_url = "https://example.com"
  config.mount_path = "/crowdbylt"
  config.callback_secret = ENV["CROWDBYLT_CALLBACK_SECRET"]
  config.builder_prompt_settings = {}
  config.current_user { current_user }
  config.admin { |user| user.respond_to?(:admin?) && user.admin? }
  config.category_options { ["New feature", "Bug fix", "UI improvement"] }
end
```

Required configuration:

- `current_user`: resolves the authenticated host user. Runtime code raises a clear `Crowdbylt::MissingConfigurationError` if this hook is missing.
- `admin`: resolves whether a user can access admin features. Missing admin configuration defaults to `false`.

Optional configuration:

- `project_name`: human-readable host project name. Defaults to `CrowdBylt`.
- `project_url`: host project URL used by builder prompts.
- `mount_path`: host mount path. Defaults to `/crowdbylt`.
- `callback_secret`: shared secret for external builder callbacks.
- `builder_prompt_settings`: hash reserved for prompt rendering settings.
- `category_options`: optional block returning the category labels shown on the submit form.

Keep app-specific category discovery in the host app. For example, a host can scan its own domain-specific folders and return labels through `config.category_options`; that scanning logic does not need to live in the engine.

## External Builder Callbacks

External builders update a build run through:

```text
POST /crowdbylt/callbacks/build_runs/:id
X-CrowdBylt-Callback-Secret: <configured callback secret>
```

JSON payload:

```json
{
  "status": "queued | building | staging_ready | staging-ready | failed",
  "staging_url": "https://preview.example.test/builds/1",
  "failure_message": "Optional failure details",
  "summary": "Optional short build log summary",
  "data": {}
}
```

Valid callbacks update the build run and card status, persist a callback event, and return the updated build-run state. Invalid secrets are rejected with `401` and invalid statuses with `422`.

## Default UI

The engine ships complete default public board, card detail, admin board, admin card detail, submission form, settings page, and stylesheet assets. Hosts do not need to copy views or CSS for normal CrowdBylt behavior.

The default stylesheet uses system fonts, CSS variables, portable app-neutral colors, and an engine-level light/dark mode toggle in the settings menu. Host apps can theme the engine by overriding CSS variables, adding their own stylesheet after `crowdbylt/application`, or copying specific engine views into the host app only when they intentionally want custom markup.

Common theme variables:

```css
:root {
  --crowdbylt-bg: #f6f8fb;
  --crowdbylt-panel: #ffffff;
  --crowdbylt-primary: #2563eb;
  --crowdbylt-text: #172033;
}
```

## Result Voting

CrowdBylt result voting is accept-only. The engine validates and records `accept` as the only result vote value, and the default public/admin card summaries show only accepted result vote totals.

## Moving Cards

CrowdBylt exposes a stage helper for moving cards through the workflow:

```ruby
Crowdbylt::StageFlow.move_card(card_id, direction)
```

Directions:

- `1`: move the card forward one stage.
- `-1`: move the card back one stage.
- `0`: reset the card to the first stage.

From Rails console:

```ruby
Crowdbylt::StageFlow.move_card(1, 1)
Crowdbylt::StageFlow.move_card(1, -1)
Crowdbylt::StageFlow.move_card(1, 0)
```

From a terminal in the host Rails app:

```bash
bundle exec rails runner 'Crowdbylt::StageFlow.move_card(1, 1)'
bundle exec rails runner 'Crowdbylt::StageFlow.move_card(1, -1)'
bundle exec rails runner 'Crowdbylt::StageFlow.move_card(1, 0)'
```

The engine also installs a Rails console shortcut:

```ruby
move_card(1, 1)
```

## Contributing

Keep host-specific behavior in configuration hooks rather than engine internals.

## License

The gem is available as open source under the terms of the [MIT License](https://opensource.org/licenses/MIT).
