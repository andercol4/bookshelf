# Admin User Management Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** An admin-only `/admin/users` page to promote/demote admins, revoke/restore access, and see each user's last sign-in.

**Architecture:** Two nullable datetime columns on `users` (`revoked_at`, `last_signed_in_at`). Revocation is enforced in the `Authentication` concern and `SessionsController#create`. One `Admin::UsersController` (index + update) inherits the existing `AdminController` Pundit gate.

**Tech Stack:** Rails 8, built-in auth (`has_secure_password`, `Session`), Pundit, Minitest, Tailwind.

**Spec:** `docs/superpowers/specs/2026-12-06-admin-user-management-design.md`

## Global Constraints

- Revoked users get the existing sign-in error verbatim: `"Try another email address or password."`
- An admin can never change their own row (no buttons rendered, `update` refuses).
- No user deletion, no email/password editing, no invitation listing.
- Before running tests in this worktree: `bin/rails tailwindcss:build` (worktrees lack built CSS).
- Run the full suite with `bin/rails test`.

## Review Focus

1. A revoked user who still has a cookie from before revocation: the next request must redirect to sign-in (Task 2 test).
2. An admin submitting a change for their own id by hand-crafted request: refused, nothing changes (Task 3 test).
3. An unknown `change` value (e.g. `"delete"`): refused with an alert, nothing changes (Task 3 test).
4. A non-admin POSTing directly to `PATCH /admin/users/:id`: redirected to root with "Not authorized." (Task 3 test).
5. Accepting an invitation counts as a sign-in and stamps `last_signed_in_at` (Task 2 test).

---

### Task 1: Columns and User model

**Files:**
- Create: `db/migrate/20261206130000_add_revoked_at_and_last_signed_in_at_to_users.rb`
- Modify: `app/models/user.rb`
- Test: `test/models/user_test.rb`

**Interfaces:**
- Produces: `users.revoked_at`, `users.last_signed_in_at` (datetime, nullable); `User#revoked? -> bool`, `User#revoke! -> void` (sets `revoked_at = Time.current`, destroys all sessions), `User#restore! -> void` (sets `revoked_at = nil`).

- [ ] **Step 1: Write failing tests** in `test/models/user_test.rb`

```ruby
test "revoke! marks the user revoked and ends their sessions" do
  user = users(:reader)
  user.sessions.create!
  user.revoke!
  assert user.reload.revoked?
  assert_empty user.sessions
end

test "restore! clears revocation" do
  user = users(:reader)
  user.revoke!
  user.restore!
  assert_not user.reload.revoked?
end
```

- [ ] **Step 2: Run** `bin/rails test test/models/user_test.rb` — expect FAIL (`undefined method 'revoke!'`).

- [ ] **Step 3: Migration.** `add_column :users, :revoked_at, :datetime` and `add_column :users, :last_signed_in_at, :datetime`, then in `up` backfill with one SQL `UPDATE users SET last_signed_in_at = (SELECT MAX(created_at) FROM sessions WHERE sessions.user_id = users.id)`. Use `change` for the columns plus `reversible { |dir| dir.up { execute ... } }` for the backfill. Run `bin/rails db:migrate` (updates `db/schema.rb`).

- [ ] **Step 4: Implement** `revoked?`, `revoke!`, `restore!` on `User`. `revoke!` wraps update + `sessions.destroy_all` in a transaction.

- [ ] **Step 5: Run** `bin/rails test test/models/user_test.rb` — expect PASS.

- [ ] **Step 6: Commit** migration, `db/schema.rb`, model, test: `"Add revoked_at and last_signed_in_at to users"`.

### Task 2: Enforce revocation at sign-in and stamp last sign-in

**Files:**
- Modify: `app/controllers/sessions_controller.rb` (`create`)
- Modify: `app/controllers/concerns/authentication.rb` (`find_session_by_cookie`, `start_new_session_for`)
- Test: `test/controllers/sessions_controller_test.rb`, `test/controllers/invitations_controller_test.rb`

**Interfaces:**
- Consumes: `User#revoked?`, `User#revoke!`, `users.revoked_at`, `users.last_signed_in_at` (Task 1).

- [ ] **Step 1: Write failing tests**

In `sessions_controller_test.rb`:

```ruby
test "create refuses a revoked user" do
  @user.revoke!
  post session_path, params: { email_address: @user.email_address, password: "password" }
  assert_redirected_to new_session_path
  assert_equal "Try another email address or password.", flash[:alert]
  assert_nil cookies[:session_id].presence
end

test "create stamps last_signed_in_at" do
  freeze_time do
    post session_path, params: { email_address: @user.email_address, password: "password" }
    assert_equal Time.current, @user.reload.last_signed_in_at
  end
end

test "a revoked user's existing cookie stops working" do
  sign_in_as(@user)
  @user.update_column(:revoked_at, Time.current) # skip revoke! so the session row survives
  get books_path
  assert_redirected_to new_session_path
end
```

In `invitations_controller_test.rb`, append to `test "PATCH /invitations/:token creates user and marks invitation accepted"` (line 77):

```ruby
assert_not_nil User.find_by(email_address: invitation.email_address).last_signed_in_at
```

- [ ] **Step 2: Run** `bin/rails test test/controllers/sessions_controller_test.rb test/controllers/invitations_controller_test.rb` — expect the four new assertions to FAIL.

- [ ] **Step 3: Implement**
  - `SessionsController#create`: treat a revoked user as a failed sign-in (`if user && !user.revoked?`).
  - `find_session_by_cookie`: `Session.joins(:user).where(users: { revoked_at: nil }).find_by(id: ...)`.
  - `start_new_session_for`: `user.touch(:last_signed_in_at)` before creating the session.

- [ ] **Step 4: Run** the same command — expect PASS. Then `bin/rails test` — expect all green.

- [ ] **Step 5: Commit** `"Block revoked users and record last sign-in"`.

### Task 3: Admin users page, actions, and nav link

**Files:**
- Modify: `config/routes.rb` — `namespace :admin do resources :users, only: [:index, :update] end`
- Create: `app/controllers/admin/users_controller.rb`
- Create: `app/views/admin/users/index.html.erb`
- Modify: `app/views/layouts/application.html.erb:38` and `:68` — add `"Users"` link after each `"Invite"` link
- Test: `test/controllers/admin/users_controller_test.rb`

**Interfaces:**
- Consumes: `User#revoked?`, `#revoke!`, `#restore!`, `revoked_at`, `last_signed_in_at` (Task 1); `AdminController` gate (existing; non-admins → `root_path`, alert `"Not authorized."`).
- Produces: `admin_users_path`, `admin_user_path(user)`; `PATCH admin_user_path(user), params: { change: "promote" | "demote" | "revoke" | "restore" }`.

- [ ] **Step 1: Write failing tests** in `test/controllers/admin/users_controller_test.rb` (`users(:one)` is admin, `users(:reader)` is not):

```ruby
test "non-admins are redirected" do
  sign_in_as users(:reader)
  get admin_users_path
  assert_redirected_to root_path
  patch admin_user_path(users(:one)), params: { change: "demote" }
  assert users(:one).reload.admin?
end

test "index lists users with last sign-in and status" do
  users(:reader).update!(last_signed_in_at: Time.zone.local(2026, 12, 1), revoked_at: Time.zone.local(2026, 12, 2))
  sign_in_as users(:one)
  get admin_users_path
  assert_response :success
  assert_select "td", text: users(:reader).email_address
  assert_select "td", text: /Revoked on December 2, 2026/
  assert_select "td", text: /ago\z/  # reader's last sign-in
  assert_select "td", text: "Never" # one@ — sign_in_as creates a session without stamping
end

test "promote and demote" do
  sign_in_as users(:one)
  patch admin_user_path(users(:reader)), params: { change: "promote" }
  assert_redirected_to admin_users_path
  assert users(:reader).reload.admin?
  patch admin_user_path(users(:reader)), params: { change: "demote" }
  assert_not users(:reader).reload.admin?
end

test "revoke and restore" do
  sign_in_as users(:one)
  patch admin_user_path(users(:reader)), params: { change: "revoke" }
  assert users(:reader).reload.revoked?
  patch admin_user_path(users(:reader)), params: { change: "restore" }
  assert_not users(:reader).reload.revoked?
end

test "admins cannot change themselves" do
  sign_in_as users(:one)
  patch admin_user_path(users(:one)), params: { change: "demote" }
  assert_redirected_to admin_users_path
  assert users(:one).reload.admin?
  get admin_users_path
  assert_select "form[action=?]", admin_user_path(users(:one)), count: 0
end

test "unknown change is refused" do
  sign_in_as users(:one)
  patch admin_user_path(users(:reader)), params: { change: "delete" }
  assert_redirected_to admin_users_path
  assert_equal "Unknown change.", flash[:alert]
end

test "navbar shows the Users link to admins only" do
  sign_in_as users(:one)
  get books_path
  assert_select "header nav a[href=?]", admin_users_path, text: "Users", count: 2
  sign_in_as users(:reader)
  get books_path
  assert_select "a[href=?]", admin_users_path, count: 0
end
```

- [ ] **Step 2: Run** `bin/rails test test/controllers/admin/users_controller_test.rb` — expect FAIL (no route).

- [ ] **Step 3: Implement controller** `class Admin::UsersController < AdminController`.
  - `index`: `@users = User.order(:email_address)`.
  - `update`: find user; if it's `Current.user`, redirect to `admin_users_path` with alert `"You can't change your own account."`; else `case params[:change]` → `update!(admin: true)` / `update!(admin: false)` / `revoke!` / `restore!`, notice `"Updated #{user.email_address}."`; any other value → alert `"Unknown change."`.

- [ ] **Step 4: Implement view and nav.**
  - `index.html.erb`: heading "Users", a table with columns Email, Role (`Admin` badge or blank), Status (`Active` or `Revoked on <%= l user.revoked_at.to_date, format: :long %>`), Last sign-in (`time_ago_in_words(...) + " ago"` or `"Never"`), Actions. For rows other than `Current.user`, two `button_to` forms: `admin_user_path(user), method: :patch, params: { change: ... }`, labels Promote/Demote and Revoke/Restore; Revoke gets `data: { turbo_confirm: "Revoke access for #{user.email_address}?" }`. Reuse the button classes from `app/views/invitations/new.html.erb`.
  - Layout: `link_to "Users", admin_users_path, class: ... if policy(:admin).access?` after each Invite link, copying that line's class.

- [ ] **Step 5: Run** `bin/rails test test/controllers/admin/users_controller_test.rb`, then `bin/rails test` — expect all green.

- [ ] **Step 6: Commit** `"Add admin users page to promote, demote, revoke and restore"`.
