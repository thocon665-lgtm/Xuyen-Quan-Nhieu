# Email/password authentication setup

The web app now uses Supabase Auth email/password accounts. Anonymous sign-in and the old browser-only passcode identity flow have been removed.

## Supabase Dashboard settings

1. Open **Authentication → Providers → Email** and ensure Email is enabled.
2. Keep **Confirm email** enabled for production.
3. Open **Authentication → URL Configuration**.
4. Set **Site URL** to the exact deployed website origin.
5. Add the deployed origin to **Redirect URLs**. Add preview origins separately if previews are used.
6. Save the settings.

The app sends the current website origin as the email-confirmation redirect and the current page URL as the password-recovery redirect. Those origins must be on the Redirect URLs allow-list.

## Data model

- `profiles`: created by the existing `on_auth_user_created` trigger.
- `characters`: rows are owned by `owner_id = auth.uid()`. The existing public roster remains readable for rows where `is_public = true`; update/delete remain owner-only.
- `player_world_state`: one row per account, containing private `custom_manors` and `palace_custom_plots` JSONB values. RLS restricts every operation to `user_id = auth.uid()`.

Never place a Supabase service-role key in this browser app. It uses the project's publishable key.

## Smoke test after configuring the deployed origin

1. Register a new account with a real inbox and verify the email.
2. Sign in using the same email/password.
3. Create a character, refresh the page, and confirm it remains.
4. Create a custom manor and edit a palace plot; refresh and confirm both remain.
5. Sign out, sign in again, and confirm the same data is restored.
6. Sign in on a second browser/device with the same account and confirm the data appears.
7. Create a second account and verify it cannot edit/delete the first account's characters or read its private world-state row.
8. Test password reset and set a new password from the email link.

Legacy character import is intentionally limited to records matching the old browser session's owner key. Local-only records without that matching legacy key remain in the browser backup and are not silently assigned to a new account.
