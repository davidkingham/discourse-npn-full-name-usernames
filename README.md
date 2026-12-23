# discourse-npn-full-name-usernames

Memberful signs members into NPN through DiscourseConnect and sends only their first name as the username. This plugin gives new members a First_Last username built from their full name, and includes a one-time task to rename existing members.

## Before you install

In Admin > Settings:

- `max username length`: raise from 20 to 30, so long names aren't cut short.
- `auth overrides username`: make sure it's off, or Memberful will set the first name back on every login.
- `prioritize username in ux`: turn off, so posts and user cards lead with the full name.

## Install

Add the repo to the plugin list in `/var/discourse/containers/app.yml`, then run `./launcher rebuild app`. The setting `npn full name usernames enabled` is on by default.

New members then get `David_Kingham`. A second David Kingham gets `David_Kingham1`. Someone with only a first name in Memberful keeps the old behavior.

## Name changes in Memberful

If a member changes their name in Memberful, say after a marriage, their username follows the next time they log in. Sarah_Jones becomes Sarah_Miller, and old @mentions update the same way as with the rename script. This only happens when the username was built from their old name, so anyone who picked their own username keeps it. It needs `auth overrides name` on, which Memberful sets up by default.

- `npn username follows name changes` (on by default) turns it on or off.

## Profile photo banner

Members who still have a letter avatar see a small banner at the top of the forum asking them to add a profile photo, with a button to their account settings. "Not now" hides it for 30 days. It disappears for good once they upload a photo.

The banner shows on lists and most other pages. It stays off discussions, Preferences, the Post page (`/submit`) and Setup (`/setup`). With discourse-npn-locations installed, a member who has neither a place nor a photo is asked for one of them at a time. The two banners take turns, four days each, and when one is answered or closed the other shows.

- `npn photo nudge enabled` (on by default) turns it on or off.
- `npn photo nudge snooze days` sets how long "Not now" hides it.
- To change the wording, search for `npn_photo_nudge` in Admin > Customize > Text.

## Avatars in @mentions

Mentions in posts show the member's avatar in front of the name. This works whether or not user status is turned on.

- `npn mention avatars enabled` (on by default) turns it on or off.
- `npn mention show full name` (off by default) shows "David Kingham" in the mention instead of "@David_Kingham". Hovering still shows the username.

It only changes how mentions look on the page. Nothing in the posts themselves changes, so turning it off puts everything back.

## Renaming existing members

Take a backup first. Then from the server:

```
cd /var/discourse
./launcher enter app
rake npn_usernames:preview
```

The preview changes nothing. It writes `/shared/npn_username_preview.csv` (on the host: `/var/discourse/shared/standalone/npn_username_preview.csv`) with every old and new username. Look it over.

It only picks members whose username is still their first name (or the first name plus a number), so anyone who chose their own username keeps it. Admins and moderators are skipped unless you add `INCLUDE_STAFF=1`. Oldest accounts go first, so they get the name without a number.

Try a small batch, check those people on the forum, then run the rest:

```
CONFIRM=yes LIMIT=5 rake npn_usernames:apply
CONFIRM=yes rake npn_usernames:apply
```

Each run writes a log CSV to `/shared/`. Every change also shows in the staff action log. Discourse updates old @mentions and quotes in the background, so that can take a while on a busy forum.

## Things to know

- Links to old profile pages like `/u/david` from outside the forum will stop working.
- Post a short note to members first so they know @David is now @David_Kingham.
- To undo one person, change their username back in their admin user page.
