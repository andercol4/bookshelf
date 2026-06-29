# Rails Auth Migration Design

**Date:** 2026-06-29
**Status:** Approved

## Summary

Replace Devise with Rails 7.1's built-in authentication generator. Add an invite-only registration flow where an admin sends email invites and invitees set their own password. Keep password reset for existing users. No public sign-up route.

---

## Architecture

The `rails generate authentication` generator produces the auth foundation:

- `User` model with `has_secure_password`
- `Session` model — each login creates a row
- `SessionsController` — login/logout
- `Authentication` concern — included in `ApplicationController`, provides `Current.user`, `require_authentication`, and `allow_unauthenticated_access`
- `PasswordsController` + `PasswordMailer` — forgot-password flow

An `Invitation` model, `InvitationsController`, and `InvitationMailer` are added on top as a standalone invite system. Devise and all its views are deleted.

---

## Database

### Migration 1 — Adapt users table
- Rename `encrypted_password` → `password_digest` (BCrypt format is identical; existing passwords continue to work)
- Drop `reset_password_token`, `reset_password_sent_at`, `remember_created_at` (Devise-only columns)
- Add `admin boolean default false not null`

### Migration 2 — Create sessions table
| Column | Type | Notes |
|---|---|---|
| `user_id` | bigint | FK to users |
| `token_digest` | string | hashed token stored in cookie |
| `user_agent` | string | |
| `ip_address` | string | |
| timestamps | | |

### Migration 3 — Create invitations table
| Column | Type | Notes |
|---|---|---|
| `email` | string | invitee email |
| `token` | string | unique, indexed |
| `invited_by_id` | bigint | FK to users (the admin) |
| `accepted_at` | datetime | null until claimed |
| `expires_at` | datetime | 7 days from creation |
| timestamps | | |

### Seeds
`db/seeds.rb` creates the first admin user (email + password). This is the only path to getting an admin into the system.

---

## Invitation Flow

1. Admin visits `GET /invitations/new` — email entry form (admin-only via `before_action`)
2. `POST /invitations` — creates `Invitation` record (secure random token, 7-day expiry), fires `InvitationMailer`
3. Invitee clicks link → `GET /invitations/:token` — shows "set your password" form; validates token is unused and unexpired
4. `PATCH /invitations/:token` — creates `User` with the given password, marks `invitation.accepted_at`, signs the user in
5. No public `/sign_up` route exists

---

## Password Reset Flow

Uses `User.generates_token_for :password_reset, expires_in: 15.minutes` (Rails 7.1 built-in). Token is signed against the user's current `password_digest`, so it auto-invalidates after a password change. No extra column needed.

1. `GET /passwords/new` — email form
2. `POST /passwords` — sends reset link via `PasswordMailer`
3. `GET /passwords/:token/edit` — new password form
4. `PATCH /passwords/:token` — updates password

The generator produces this flow; only the mailer views need to be written.

---

## Routes

```ruby
resource :session, only: [:new, :create, :destroy]
resources :passwords, param: :token, only: [:new, :create, :edit, :update]
resources :invitations, param: :token, only: [:new, :create, :show, :update]
```

---

## Compatibility / Find-and-Replace

| Old (Devise) | New (Rails auth) |
|---|---|
| `authenticate_user!` | `require_authentication` |
| `current_user` | `Current.user` |
| `user_signed_in?` | `Current.user.present?` |
| `destroy_user_session_path` | `session_path` (DELETE) |
| `devise_for :users` | `resource :session` + `resources :passwords` + `resources :invitations` |

### Files removed
- `gem 'devise'` from Gemfile
- `config/initializers/devise.rb`
- `app/views/devise/` (entire directory)
- `db/migrate/20240210061806_devise_create_users.rb` is kept (historical), but superseded by new migrations

### Tests
- Remove `include Devise::Test::IntegrationHelpers` and `sign_in users(:one)`
- Add a `sign_in_as(user)` test helper that posts to the session endpoint or inserts a `Session` record directly and sets the cookie
- Update `users.yml` fixture to include a valid `password_digest` value

---

## Admin

- `admin` boolean on `User` (default: false)
- `InvitationsController` requires `Current.user.admin?` via `before_action`
- First admin created via `db/seeds.rb`
- No admin promotion UI in scope — promote via console or seeds
