# Admin user management — design

## Why
Admins can invite people but have no way, short of the Rails console, to change
someone's role or cut off access. This adds one admin-only screen for that.

## Goals
- Promote / demote a user's admin status.
- Revoke a user's access (signed out now, can't sign in) and restore it later with
  their account and password intact.
- Show each user's last sign-in.

## Non-goals
- Deleting users, editing emails/passwords, per-library permissions, listing or
  cancelling pending invitations, audit log of who changed what.

## Anti-goals
- Locking every admin out of the app.
- A revoked user keeping a working session.

## Approaches
- **A. `revoked_at` timestamp on users (picked).** Revoke sets it and destroys the
  user's sessions; sign-in refuses revoked users; restore clears it. Keeps the
  account and shows when access was revoked.
- B. Delete user, re-invite to restore. Rejected: restore creates a new account,
  and deletes fail on `libraries.user_id` / `invitations.invited_by_id`.
- C. Scramble password + destroy sessions. Rejected: no visible revoked state, and
  restore forces a password reset.

## Design
- **Migration:** add `users.revoked_at` and `users.last_signed_in_at` (datetimes,
  nullable). Backfill `last_signed_in_at` from each user's newest session.
- **Model:** `User#revoked?`; `revoke!` sets `revoked_at` and destroys sessions;
  `restore!` clears it.
- **Auth:** `SessionsController#create` rejects revoked users with the same
  generic "Try another email address or password." message.
  `start_new_session_for` stamps `last_signed_in_at` (covers sign-in and invite
  acceptance). Session lookup also ignores sessions of revoked users, as a belt
  for any session created between check and revoke. Any signed-in request also
  refreshes `last_signed_in_at`, at most once a minute (added after review).
- **Screen:** `Admin::UsersController < AdminController` (existing admin gate),
  routes `namespace :admin { resources :users, only: [:index, :update] }`.
  Index lists email, Admin badge, status (Active / Revoked on <date>), last
  sign-in (or "Never"), and buttons Promote/Demote, Revoke/Restore.
  `update` takes one of those four actions.
- **Guard:** an admin can't change their own row (no buttons, and `update`
  refuses). This also guarantees at least one admin always remains.
- **Nav:** "Users" link beside "Invite" in desktop nav and phone drawer, shown
  to admins.
- **Tests:** controller tests for the gate, each action, and the self-change
  refusal; a sessions test that a revoked user can't sign in and that their
  existing cookie stops working.

## Left to the builder
Button styling and table layout, following existing views.
