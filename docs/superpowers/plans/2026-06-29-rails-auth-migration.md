# Rails Auth Migration Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Replace Devise with Rails 7.1 built-in authentication, add admin-controlled email invite flow, keep password reset for existing users.

**Architecture:** Run `rails generate authentication` to scaffold Session model, Authentication concern, SessionsController, and PasswordsController. Migrate the users table in place (rename `encrypted_password` → `password_digest` — BCrypt format is identical so existing hashes work). Remove Devise entirely. Add an Invitation model/controller/mailer on top for invite-only registration. No public sign-up route.

**Tech Stack:** Rails 7.1, `has_secure_password` (BCrypt), ActionMailer, Minitest, Tailwind CSS

## Global Constraints

- No new gems — Rails built-ins only
- Existing `email` column name is kept (do not rename to `email_address` — update all generator output accordingly)
- All existing tests must pass after Task 3
- Tailwind CSS for all new views (match existing class conventions in `app/views/devise/sessions/new.html.erb`)

---

## File Map

| File | Action | Purpose |
|------|--------|---------|
| `app/models/session.rb` | Create (generator) | Session record per login |
| `app/models/current.rb` | Create (generator) | Thread-local `Current.user` |
| `app/controllers/concerns/authentication.rb` | Create (generator) | `require_authentication`, `Current.user` |
| `app/controllers/sessions_controller.rb` | Create (generator) + edit | Login/logout |
| `app/controllers/passwords_controller.rb` | Create (generator) + edit | Password reset flow |
| `app/mailers/passwords_mailer.rb` | Create (generator) + edit | Reset email |
| `app/views/sessions/new.html.erb` | Create | Login form (Tailwind) |
| `app/views/passwords/new.html.erb` | Create | Forgot-password form |
| `app/views/passwords/edit.html.erb` | Create | New-password form |
| `app/views/passwords_mailer/reset.html.erb` | Create | Reset email body |
| `app/views/passwords_mailer/reset.text.erb` | Create | Reset email body (text) |
| `app/models/user.rb` | Modify | Remove Devise, add `has_secure_password` |
| `app/controllers/application_controller.rb` | Modify | Include Authentication concern |
| `app/views/layouts/application.html.erb` | Modify | `Current.user` instead of Devise helpers |
| `config/routes.rb` | Modify | Replace `devise_for` with new routes |
| `Gemfile` | Modify | Remove `gem 'devise'` |
| `db/migrate/TIMESTAMP_adapt_users_for_rails_auth.rb` | Create | Rename column, drop Devise cols, add admin |
| `app/models/invitation.rb` | Create | Invite record with token + expiry |
| `db/migrate/TIMESTAMP_create_invitations.rb` | Create | invitations table |
| `app/controllers/invitations_controller.rb` | Create | Admin creates; invitee accepts |
| `app/mailers/invitation_mailer.rb` | Create | Sends invite link |
| `app/views/invitations/new.html.erb` | Create | Admin sends invite |
| `app/views/invitations/show.html.erb` | Create | Invitee sets password |
| `app/views/invitation_mailer/invite.html.erb` | Create | Invite email body |
| `app/views/invitation_mailer/invite.text.erb` | Create | Invite email body (text) |
| `db/seeds.rb` | Create/Modify | First admin user |
| `test/fixtures/users.yml` | Modify | Add `password_digest` and `admin` |
| `test/test_helper.rb` | Modify | Add `sign_in_as` helper |
| `test/controllers/books_controller_test.rb` | Modify | Use `sign_in_as` instead of Devise |
| `test/models/invitation_test.rb` | Create | Invitation model tests |
| `test/controllers/invitations_controller_test.rb` | Create | Invitation flow tests |
| `test/mailers/invitation_mailer_test.rb` | Create | Mailer tests |
| `config/initializers/devise.rb` | Delete | |
| `app/views/devise/` | Delete | |

---

### Task 1: Run rails generate authentication and adapt to use `email`

**Files:**
- Create: `app/models/session.rb`, `app/models/current.rb`, `app/controllers/concerns/authentication.rb`, `app/controllers/sessions_controller.rb`, `app/controllers/passwords_controller.rb`, `app/mailers/passwords_mailer.rb`, `app/views/sessions/new.html.erb`, `app/views/passwords/new.html.erb`, `app/views/passwords/edit.html.erb`

**Interfaces:**
- Produces: `Authentication` concern with `require_authentication`, `allow_unauthenticated_access`, `start_new_session_for(user)`, `terminate_session`
- Produces: `Current.user` (via `Current.session.user`)
- Produces: `Session` model with `belongs_to :user`, `has_secure_token`

- [ ] **Step 1: Run the generator**

```bash
rails generate authentication
```

The generator creates session model, current model, controllers, concern, mailer, views, and two migrations.

- [ ] **Step 2: Delete the generated password_digest migration**

The generator creates `db/migrate/TIMESTAMP_add_password_digest_to_users.rb`. Delete it — the users table migration is handled in Task 2.

```bash
rm db/migrate/*add_password_digest_to_users*
```

- [ ] **Step 3: Run only the sessions migration**

```bash
bin/rails db:migrate
```

Expected output includes `CreateSessions`.

- [ ] **Step 4: Update SessionsController to use `email` instead of `email_address`**

Open `app/controllers/sessions_controller.rb`. Find the `create` action and change the permitted param:

```ruby
# Before (generated):
if user = User.authenticate_by(params.permit(:email_address, :password))

# After:
if user = User.authenticate_by(params.permit(:email, :password))
```

- [ ] **Step 5: Update PasswordsController to use `email`**

Open `app/controllers/passwords_controller.rb`. Find the `create` action and change the lookup:

```ruby
# Before (generated):
if user = User.find_by(email_address: params[:email_address])

# After:
if user = User.find_by(email: params[:email])
```

- [ ] **Step 6: Update PasswordsMailer to use `email`**

Open `app/mailers/passwords_mailer.rb`. Change `user.email_address` to `user.email`:

```ruby
# Before (generated):
mail to: user.email_address, subject: "Reset your password"

# After:
mail to: user.email, subject: "Reset your password"
```

- [ ] **Step 7: Rewrite sessions/new.html.erb with Tailwind**

Replace the generated plain view with:

```erb
<div class="grid gap-2 mb-6 md:grid-cols-5">
  <h2 class="p-6 text-4xl">Log in</h2>

  <%= form_with url: session_path, html: { class: "m-6 col-span-4" } do |f| %>
    <div class="m-2">
      <%= f.label :email, class: "block mb-2 text-sm font-medium text-gray-900" %>
      <%= f.email_field :email, autofocus: true, autocomplete: "email",
            class: "bg-gray-50 border border-gray-300 text-gray-900 text-sm rounded-lg focus:ring-blue-500 focus:border-blue-500 block w-full p-2.5" %>
    </div>

    <div class="m-2">
      <%= f.label :password, class: "block mb-2 text-sm font-medium text-gray-900" %>
      <%= f.password_field :password, autocomplete: "current-password",
            class: "bg-gray-50 border border-gray-300 text-gray-900 text-sm rounded-lg focus:ring-blue-500 focus:border-blue-500 block w-full p-2.5" %>
    </div>

    <div class="actions m-2">
      <%= f.submit "Log in",
            class: "bg-stone-50 border border-indigo-700 rounded-md px-2 text-indigo-700 hover:border-stone-50 hover:bg-indigo-600 hover:text-stone-50" %>
    </div>

    <div class="m-2">
      <%= link_to "Forgot password?", new_password_path, class: "text-sm text-indigo-600 hover:underline" %>
    </div>
  <% end %>
</div>
```

- [ ] **Step 8: Rewrite passwords/new.html.erb with Tailwind**

```erb
<div class="grid gap-2 mb-6 md:grid-cols-5">
  <h2 class="p-6 text-4xl">Forgot password?</h2>

  <%= form_with url: passwords_path, html: { class: "m-6 col-span-4" } do |f| %>
    <div class="m-2">
      <%= f.label :email, class: "block mb-2 text-sm font-medium text-gray-900" %>
      <%= f.email_field :email, autofocus: true, autocomplete: "email",
            class: "bg-gray-50 border border-gray-300 text-gray-900 text-sm rounded-lg focus:ring-blue-500 focus:border-blue-500 block w-full p-2.5" %>
    </div>

    <div class="actions m-2">
      <%= f.submit "Send reset instructions",
            class: "bg-stone-50 border border-indigo-700 rounded-md px-2 text-indigo-700 hover:border-stone-50 hover:bg-indigo-600 hover:text-stone-50" %>
    </div>
  <% end %>
</div>
```

- [ ] **Step 9: Rewrite passwords/edit.html.erb with Tailwind**

```erb
<div class="grid gap-2 mb-6 md:grid-cols-5">
  <h2 class="p-6 text-4xl">Set new password</h2>

  <%= form_with url: password_path(params[:token]), method: :patch, html: { class: "m-6 col-span-4" } do |f| %>
    <div class="m-2">
      <%= f.label :password, "New password", class: "block mb-2 text-sm font-medium text-gray-900" %>
      <%= f.password_field :password, autocomplete: "new-password",
            class: "bg-gray-50 border border-gray-300 text-gray-900 text-sm rounded-lg focus:ring-blue-500 focus:border-blue-500 block w-full p-2.5" %>
    </div>

    <div class="m-2">
      <%= f.label :password_confirmation, "Confirm new password", class: "block mb-2 text-sm font-medium text-gray-900" %>
      <%= f.password_field :password_confirmation, autocomplete: "new-password",
            class: "bg-gray-50 border border-gray-300 text-gray-900 text-sm rounded-lg focus:ring-blue-500 focus:border-blue-500 block w-full p-2.5" %>
    </div>

    <div class="actions m-2">
      <%= f.submit "Update password",
            class: "bg-stone-50 border border-indigo-700 rounded-md px-2 text-indigo-700 hover:border-stone-50 hover:bg-indigo-600 hover:text-stone-50" %>
    </div>
  <% end %>
</div>
```

- [ ] **Step 10: Write reset password mailer views**

Create `app/views/passwords_mailer/reset.html.erb`:

```erb
<p>You requested a password reset.</p>
<p><%= link_to "Reset your password", edit_password_url(@token) %></p>
<p>This link expires in 15 minutes. If you didn't request this, ignore this email.</p>
```

Create `app/views/passwords_mailer/reset.text.erb`:

```
You requested a password reset.

Reset your password: <%= edit_password_url(@token) %>

This link expires in 15 minutes. If you didn't request this, ignore this email.
```

Check `app/mailers/passwords_mailer.rb` to confirm the instance variable name (`@token`). The generated mailer sets `@token = user.generate_token_for(:password_reset)` and passes it to the view — confirm the variable name matches what you put in the views.

- [ ] **Step 11: Commit**

```bash
git add app/models/session.rb app/models/current.rb app/controllers/concerns/authentication.rb \
  app/controllers/sessions_controller.rb app/controllers/passwords_controller.rb \
  app/mailers/passwords_mailer.rb app/views/sessions/ app/views/passwords/ \
  app/views/passwords_mailer/ db/migrate/*create_sessions* db/schema.rb
git commit -m "feat: scaffold rails built-in authentication"
```

---

### Task 2: Migrate the users table

**Files:**
- Create: `db/migrate/TIMESTAMP_adapt_users_for_rails_auth.rb`

**Interfaces:**
- Produces: `users` table with `password_digest` (renamed from `encrypted_password`), `admin boolean default false`, no Devise columns

- [ ] **Step 1: Generate the migration**

```bash
rails generate migration AdaptUsersForRailsAuth
```

- [ ] **Step 2: Write the migration**

Open the generated file and replace its contents:

```ruby
class AdaptUsersForRailsAuth < ActiveRecord::Migration[7.1]
  def change
    remove_index :users, column: :reset_password_token, if_exists: true
    rename_column :users, :encrypted_password, :password_digest
    remove_column :users, :reset_password_token, :string
    remove_column :users, :reset_password_sent_at, :datetime
    remove_column :users, :remember_created_at, :datetime
    add_column :users, :admin, :boolean, default: false, null: false
  end
end
```

- [ ] **Step 3: Run migration**

```bash
bin/rails db:migrate
```

Expected: migration runs without errors, `db/schema.rb` shows `password_digest`, `admin`, no Devise columns.

- [ ] **Step 4: Commit**

```bash
git add db/migrate/*adapt_users* db/schema.rb
git commit -m "feat: adapt users table for rails auth (rename encrypted_password, add admin)"
```

---

### Task 3: Swap auth system — remove Devise, wire Rails auth

This task makes the switch. It ends with a passing test suite.

**Files:**
- Modify: `app/models/user.rb`
- Modify: `app/controllers/application_controller.rb`
- Modify: `app/views/layouts/application.html.erb`
- Modify: `config/routes.rb`
- Modify: `Gemfile`
- Modify: `test/fixtures/users.yml`
- Modify: `test/test_helper.rb`
- Modify: `test/controllers/books_controller_test.rb`
- Delete: `config/initializers/devise.rb`
- Delete: `app/views/devise/` (entire directory)

**Interfaces:**
- Consumes: `Authentication` concern from Task 1
- Produces: `Current.user` available in all controllers and views; `require_authentication` enforced globally

- [ ] **Step 1: Update User model**

Replace `app/models/user.rb` entirely:

```ruby
class User < ApplicationRecord
  has_secure_password
  has_many :sessions, dependent: :destroy

  generates_token_for :password_reset, expires_in: 15.minutes do
    password_salt.last(10)
  end

  validates :email, presence: true, uniqueness: true,
            format: { with: URI::MailTo::EMAIL_REGEXP }
end
```

- [ ] **Step 2: Update ApplicationController**

Replace `app/controllers/application_controller.rb`:

```ruby
class ApplicationController < ActionController::Base
  include Authentication
end
```

- [ ] **Step 3: Update routes**

Replace `config/routes.rb`:

```ruby
Rails.application.routes.draw do
  resource :session, only: [:new, :create, :destroy]
  resources :passwords, param: :token, only: [:new, :create, :edit, :update]
  resources :invitations, param: :token, only: [:new, :create, :show, :update]

  root to: "books#index"

  resources :libraries
  resources :books do
    collection do
      get :new_import
      post :import
    end
  end
  resources :authors
  resources :series

  get "up" => "rails/health#show", as: :rails_health_check
end
```

- [ ] **Step 4: Update layout**

In `app/views/layouts/application.html.erb`, find:

```erb
<% if user_signed_in? %>
  <%= link_to "Sign out", destroy_user_session_path, {class: "text-lg no-underline text-gray-900 hover:text-blue-900 ml-2", data: { "turbo-method": :delete }} %>
<% end %>
```

Replace with:

```erb
<% if Current.user %>
  <%= link_to "Sign out", session_path, {class: "text-lg no-underline text-gray-900 hover:text-blue-900 ml-2", data: { "turbo-method": :delete }} %>
<% end %>
```

- [ ] **Step 5: Remove Devise gem and run bundle**

In `Gemfile`, delete the line:

```ruby
gem 'devise'
```

Then run:

```bash
bundle install
```

- [ ] **Step 6: Delete Devise files**

```bash
rm config/initializers/devise.rb
rm -rf app/views/devise
```

- [ ] **Step 7: Update users fixture**

Replace `test/fixtures/users.yml`:

```yaml
<% require "bcrypt" %>

one:
  email: "email_one@email.com"
  password_digest: <%= BCrypt::Password.create("password", cost: 1) %>
  admin: true
```

`cost: 1` keeps fixture hashing fast in test runs.

- [ ] **Step 8: Add sign_in_as helper to test_helper.rb**

In `test/test_helper.rb`, add after the `ActiveSupport::TestCase` block:

```ruby
class ActionDispatch::IntegrationTest
  def sign_in_as(user, password: "password")
    post session_url, params: { email: user.email, password: password }
  end
end
```

- [ ] **Step 9: Update books_controller_test.rb**

In `test/controllers/books_controller_test.rb`:

Remove the line:
```ruby
include Devise::Test::IntegrationHelpers
```

Change the setup block from:
```ruby
setup do
  sign_in users(:one)
end
```

To:
```ruby
setup do
  sign_in_as users(:one)
end
```

- [ ] **Step 10: Run the test suite**

```bash
bin/rails test
```

Expected: all existing tests pass. If any test references Devise helpers (`sign_in`, `user_signed_in?`, `devise_mapping`), fix them by applying the same pattern as Step 9.

- [ ] **Step 11: Commit**

```bash
git add app/models/user.rb app/controllers/application_controller.rb \
  app/views/layouts/application.html.erb config/routes.rb Gemfile Gemfile.lock \
  test/fixtures/users.yml test/test_helper.rb test/controllers/books_controller_test.rb
git commit -m "feat: replace devise with rails built-in authentication"
```

---

### Task 4: Invitation model

**Files:**
- Create: `db/migrate/TIMESTAMP_create_invitations.rb`
- Create: `app/models/invitation.rb`
- Create: `test/models/invitation_test.rb`

**Interfaces:**
- Produces: `Invitation` model with `pending?`, `belongs_to :invited_by, class_name: "User"`, auto-generated `token`, auto-set `expires_at` (7 days)

- [ ] **Step 1: Write the failing tests**

Create `test/models/invitation_test.rb`:

```ruby
require "test_helper"

class InvitationTest < ActiveSupport::TestCase
  def valid_invitation
    Invitation.new(email: "new@example.com", invited_by: users(:one))
  end

  test "pending? is true for unused, unexpired invitation" do
    inv = valid_invitation
    inv.save!
    assert inv.pending?
  end

  test "pending? is false when accepted_at is set" do
    inv = valid_invitation
    inv.save!
    inv.update!(accepted_at: Time.current)
    assert_not inv.pending?
  end

  test "pending? is false when expired" do
    inv = valid_invitation
    inv.save!
    inv.update!(expires_at: 1.second.ago)
    assert_not inv.pending?
  end

  test "generates a token on create" do
    inv = valid_invitation
    inv.save!
    assert_not_nil inv.token
    assert inv.token.length > 20
  end

  test "sets expires_at to 7 days from creation" do
    freeze_time do
      inv = valid_invitation
      inv.save!
      assert_in_delta 7.days.from_now, inv.expires_at, 1.second
    end
  end

  test "is invalid without email" do
    inv = Invitation.new(invited_by: users(:one))
    assert_not inv.valid?
    assert_includes inv.errors[:email], "can't be blank"
  end

  test "is invalid with malformed email" do
    inv = Invitation.new(email: "not-an-email", invited_by: users(:one))
    assert_not inv.valid?
    assert inv.errors[:email].any?
  end

  test "token is unique" do
    inv1 = valid_invitation
    inv1.save!
    inv2 = Invitation.new(email: "other@example.com", invited_by: users(:one))
    inv2.save!
    assert_not_equal inv1.token, inv2.token
  end
end
```

- [ ] **Step 2: Run tests to confirm they fail**

```bash
bin/rails test test/models/invitation_test.rb
```

Expected: errors like "uninitialized constant Invitation".

- [ ] **Step 3: Generate the migration**

```bash
rails generate migration CreateInvitations
```

- [ ] **Step 4: Write the migration**

```ruby
class CreateInvitations < ActiveRecord::Migration[7.1]
  def change
    create_table :invitations do |t|
      t.string :email, null: false
      t.string :token, null: false
      t.references :invited_by, null: false, foreign_key: { to_table: :users }
      t.datetime :accepted_at
      t.datetime :expires_at, null: false

      t.timestamps
    end

    add_index :invitations, :token, unique: true
    add_index :invitations, :email
  end
end
```

- [ ] **Step 5: Run migration**

```bash
bin/rails db:migrate
```

- [ ] **Step 6: Write the Invitation model**

Create `app/models/invitation.rb`:

```ruby
class Invitation < ApplicationRecord
  belongs_to :invited_by, class_name: "User"

  validates :email, presence: true, format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :token, presence: true, uniqueness: true

  before_validation :generate_token, on: :create
  before_validation :set_expiry, on: :create

  def pending?
    accepted_at.nil? && expires_at > Time.current
  end

  private

  def generate_token
    self.token ||= SecureRandom.urlsafe_base64(32)
  end

  def set_expiry
    self.expires_at ||= 7.days.from_now
  end
end
```

- [ ] **Step 7: Run tests to confirm they pass**

```bash
bin/rails test test/models/invitation_test.rb
```

Expected: all tests pass.

- [ ] **Step 8: Commit**

```bash
git add app/models/invitation.rb db/migrate/*create_invitations* db/schema.rb \
  test/models/invitation_test.rb
git commit -m "feat: add Invitation model with token and expiry"
```

---

### Task 5: InvitationMailer

**Files:**
- Create: `app/mailers/invitation_mailer.rb`
- Create: `app/views/invitation_mailer/invite.html.erb`
- Create: `app/views/invitation_mailer/invite.text.erb`
- Create: `test/mailers/invitation_mailer_test.rb`

**Interfaces:**
- Consumes: `Invitation` with `email`, `token`
- Produces: `InvitationMailer.invite(invitation)` — sends email to `invitation.email` with a link to `invitation_url(invitation.token)`

- [ ] **Step 1: Write the failing mailer test**

Create `test/mailers/invitation_mailer_test.rb`:

```ruby
require "test_helper"

class InvitationMailerTest < ActionMailer::TestCase
  setup do
    @invitation = Invitation.create!(
      email: "invitee@example.com",
      invited_by: users(:one)
    )
  end

  test "invite sends to the invitee email" do
    mail = InvitationMailer.invite(@invitation)
    assert_equal ["invitee@example.com"], mail.to
  end

  test "invite subject mentions bookshelf" do
    mail = InvitationMailer.invite(@invitation)
    assert_match /bookshelf/i, mail.subject
  end

  test "invite body includes the accept link" do
    mail = InvitationMailer.invite(@invitation)
    assert_match invitation_url(@invitation.token), mail.body.encoded
  end
end
```

- [ ] **Step 2: Run tests to confirm they fail**

```bash
bin/rails test test/mailers/invitation_mailer_test.rb
```

Expected: "uninitialized constant InvitationMailer".

- [ ] **Step 3: Create the mailer**

Create `app/mailers/invitation_mailer.rb`:

```ruby
class InvitationMailer < ApplicationMailer
  def invite(invitation)
    @invitation = invitation
    mail(to: invitation.email, subject: "You've been invited to Bookshelf")
  end
end
```

- [ ] **Step 4: Create the HTML email view**

Create `app/views/invitation_mailer/invite.html.erb`:

```erb
<p>You've been invited to join Bookshelf.</p>
<p><%= link_to "Accept invitation", invitation_url(@invitation.token) %></p>
<p>This invitation expires in 7 days. If you did not expect this email, you can safely ignore it.</p>
```

- [ ] **Step 5: Create the text email view**

Create `app/views/invitation_mailer/invite.text.erb`:

```
You've been invited to join Bookshelf.

Accept your invitation: <%= invitation_url(@invitation.token) %>

This invitation expires in 7 days. If you did not expect this email, you can safely ignore it.
```

- [ ] **Step 6: Run mailer tests**

```bash
bin/rails test test/mailers/invitation_mailer_test.rb
```

Expected: all 3 tests pass.

- [ ] **Step 7: Commit**

```bash
git add app/mailers/invitation_mailer.rb app/views/invitation_mailer/ \
  test/mailers/invitation_mailer_test.rb
git commit -m "feat: add InvitationMailer"
```

---

### Task 6: InvitationsController and views

**Files:**
- Create: `app/controllers/invitations_controller.rb`
- Create: `app/views/invitations/new.html.erb`
- Create: `app/views/invitations/show.html.erb`
- Create: `test/controllers/invitations_controller_test.rb`

**Interfaces:**
- Consumes: `Authentication` concern's `require_authentication`, `allow_unauthenticated_access`, `start_new_session_for(user)`, `Current.user`
- Consumes: `Invitation` model (`pending?`, `token`, `email`)
- Consumes: `InvitationMailer.invite(invitation).deliver_later`
- Produces: admin flow: `GET /invitations/new` + `POST /invitations`; accept flow: `GET /invitations/:token` + `PATCH /invitations/:token`

- [ ] **Step 1: Write the failing tests**

Create `test/controllers/invitations_controller_test.rb`:

```ruby
require "test_helper"

class InvitationsControllerTest < ActionDispatch::IntegrationTest
  # Admin flows

  test "GET /invitations/new redirects non-admins" do
    sign_in_as users(:one).tap { |u| u.update!(admin: false) }
    get new_invitation_path
    assert_redirected_to root_path
  end

  test "GET /invitations/new renders form for admins" do
    sign_in_as users(:one)
    get new_invitation_path
    assert_response :success
  end

  test "POST /invitations creates invitation and redirects" do
    sign_in_as users(:one)
    assert_difference "Invitation.count", 1 do
      post invitations_path, params: { invitation: { email: "new@example.com" } }
    end
    assert_redirected_to root_path
  end

  test "POST /invitations enqueues mailer" do
    sign_in_as users(:one)
    assert_enqueued_email_with InvitationMailer, :invite do
      post invitations_path, params: { invitation: { email: "new@example.com" } }
    end
  end

  test "POST /invitations with invalid email re-renders form" do
    sign_in_as users(:one)
    assert_no_difference "Invitation.count" do
      post invitations_path, params: { invitation: { email: "not-an-email" } }
    end
    assert_response :unprocessable_entity
  end

  # Accept flows

  test "GET /invitations/:token shows accept form for pending invitation" do
    invitation = Invitation.create!(email: "inv@example.com", invited_by: users(:one))
    get invitation_path(invitation.token)
    assert_response :success
  end

  test "GET /invitations/:token redirects for invalid token" do
    get invitation_path("fake-token")
    assert_redirected_to root_path
  end

  test "GET /invitations/:token redirects for expired invitation" do
    invitation = Invitation.create!(email: "inv@example.com", invited_by: users(:one))
    invitation.update!(expires_at: 1.second.ago)
    get invitation_path(invitation.token)
    assert_redirected_to root_path
  end

  test "PATCH /invitations/:token creates user and signs them in" do
    invitation = Invitation.create!(email: "inv@example.com", invited_by: users(:one))
    assert_difference "User.count", 1 do
      patch invitation_path(invitation.token), params: {
        password: "securepass123",
        password_confirmation: "securepass123"
      }
    end
    assert_redirected_to root_path
    invitation.reload
    assert_not_nil invitation.accepted_at
  end

  test "PATCH /invitations/:token with mismatched passwords re-renders form" do
    invitation = Invitation.create!(email: "inv@example.com", invited_by: users(:one))
    assert_no_difference "User.count" do
      patch invitation_path(invitation.token), params: {
        password: "securepass123",
        password_confirmation: "different"
      }
    end
    assert_response :unprocessable_entity
  end
end
```

- [ ] **Step 2: Run tests to confirm they fail**

```bash
bin/rails test test/controllers/invitations_controller_test.rb
```

Expected: errors about uninitialized constant or routing errors.

- [ ] **Step 3: Create the controller**

Create `app/controllers/invitations_controller.rb`:

```ruby
class InvitationsController < ApplicationController
  allow_unauthenticated_access only: [:show, :update]
  before_action :require_admin, only: [:new, :create]

  def new
    @invitation = Invitation.new
  end

  def create
    @invitation = Invitation.new(invitation_params.merge(invited_by: Current.user))
    if @invitation.save
      InvitationMailer.invite(@invitation).deliver_later
      redirect_to root_path, notice: "Invitation sent to #{@invitation.email}."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def show
    @invitation = find_pending_invitation
    redirect_to root_path, alert: "Invalid or expired invitation." and return unless @invitation
    @user = User.new(email: @invitation.email)
  end

  def update
    @invitation = find_pending_invitation
    redirect_to root_path, alert: "Invalid or expired invitation." and return unless @invitation

    @user = User.new(
      email: @invitation.email,
      password: params[:password],
      password_confirmation: params[:password_confirmation]
    )

    if @user.save
      @invitation.update!(accepted_at: Time.current)
      start_new_session_for(@user)
      redirect_to root_path, notice: "Welcome! Your account has been created."
    else
      render :show, status: :unprocessable_entity
    end
  end

  private

  def invitation_params
    params.require(:invitation).permit(:email)
  end

  def find_pending_invitation
    invitation = Invitation.find_by(token: params[:token])
    invitation if invitation&.pending?
  end

  def require_admin
    redirect_to root_path, alert: "Not authorized." unless Current.user&.admin?
  end
end
```

- [ ] **Step 4: Create the admin invite form view**

Create `app/views/invitations/new.html.erb`:

```erb
<div class="grid gap-2 mb-6 md:grid-cols-5">
  <h2 class="p-6 text-4xl">Invite a user</h2>

  <%= form_with model: @invitation, url: invitations_path, html: { class: "m-6 col-span-4" } do |f| %>
    <% if @invitation.errors.any? %>
      <div class="m-2 text-red-600 text-sm">
        <% @invitation.errors.full_messages.each do |message| %>
          <p><%= message %></p>
        <% end %>
      </div>
    <% end %>

    <div class="m-2">
      <%= f.label :email, class: "block mb-2 text-sm font-medium text-gray-900" %>
      <%= f.email_field :email, autofocus: true,
            class: "bg-gray-50 border border-gray-300 text-gray-900 text-sm rounded-lg focus:ring-blue-500 focus:border-blue-500 block w-full p-2.5" %>
    </div>

    <div class="actions m-2">
      <%= f.submit "Send invitation",
            class: "bg-stone-50 border border-indigo-700 rounded-md px-2 text-indigo-700 hover:border-stone-50 hover:bg-indigo-600 hover:text-stone-50" %>
    </div>
  <% end %>
</div>
```

- [ ] **Step 5: Create the accept invitation view**

Create `app/views/invitations/show.html.erb`:

```erb
<div class="grid gap-2 mb-6 md:grid-cols-5">
  <h2 class="p-6 text-4xl">Accept invitation</h2>

  <div class="m-6 col-span-4">
    <p class="mb-4 text-sm text-gray-600">Creating account for <strong><%= @invitation.email %></strong></p>

    <% if @user&.errors&.any? %>
      <div class="mb-4 text-red-600 text-sm">
        <% @user.errors.full_messages.each do |message| %>
          <p><%= message %></p>
        <% end %>
      </div>
    <% end %>

    <%= form_with url: invitation_path(@invitation.token), method: :patch do |f| %>
      <div class="m-2">
        <%= f.label :password, "Password", class: "block mb-2 text-sm font-medium text-gray-900" %>
        <%= f.password_field :password, autocomplete: "new-password",
              class: "bg-gray-50 border border-gray-300 text-gray-900 text-sm rounded-lg focus:ring-blue-500 focus:border-blue-500 block w-full p-2.5" %>
      </div>

      <div class="m-2">
        <%= f.label :password_confirmation, "Confirm password", class: "block mb-2 text-sm font-medium text-gray-900" %>
        <%= f.password_field :password_confirmation, autocomplete: "new-password",
              class: "bg-gray-50 border border-gray-300 text-gray-900 text-sm rounded-lg focus:ring-blue-500 focus:border-blue-500 block w-full p-2.5" %>
      </div>

      <div class="actions m-2">
        <%= f.submit "Create account",
              class: "bg-stone-50 border border-indigo-700 rounded-md px-2 text-indigo-700 hover:border-stone-50 hover:bg-indigo-600 hover:text-stone-50" %>
      </div>
    <% end %>
  </div>
</div>
```

- [ ] **Step 6: Run controller tests**

```bash
bin/rails test test/controllers/invitations_controller_test.rb
```

Expected: all tests pass. Fix any failures before continuing.

- [ ] **Step 7: Run the full test suite**

```bash
bin/rails test
```

Expected: all tests pass.

- [ ] **Step 8: Commit**

```bash
git add app/controllers/invitations_controller.rb app/views/invitations/ \
  test/controllers/invitations_controller_test.rb
git commit -m "feat: add invitation flow (admin invite, token-based accept)"
```

---

### Task 7: Seeds for first admin

**Files:**
- Modify: `db/seeds.rb`

**Interfaces:**
- Produces: first `User` with `admin: true`, created idempotently (safe to re-run)

- [ ] **Step 1: Write seeds.rb**

```ruby
admin_email = ENV.fetch("ADMIN_EMAIL", "admin@example.com")
admin_password = ENV.fetch("ADMIN_PASSWORD", "changeme123!")

unless User.exists?(email: admin_email)
  User.create!(
    email: admin_email,
    password: admin_password,
    password_confirmation: admin_password,
    admin: true
  )
  puts "Created admin: #{admin_email}"
else
  puts "Admin already exists: #{admin_email}"
end
```

- [ ] **Step 2: Run seeds in development**

```bash
ADMIN_EMAIL=you@example.com ADMIN_PASSWORD=yourpassword bin/rails db:seed
```

Expected: "Created admin: you@example.com"

- [ ] **Step 3: Verify login works**

Start the server (`bin/dev`) and visit `/session/new`. Log in with the seeded credentials. Confirm you land on the books index.

- [ ] **Step 4: Commit**

```bash
git add db/seeds.rb
git commit -m "feat: seed first admin user via env vars"
```
