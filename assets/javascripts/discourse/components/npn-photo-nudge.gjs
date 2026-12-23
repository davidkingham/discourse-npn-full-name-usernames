import Component from "@glimmer/component";
import { tracked } from "@glimmer/tracking";
import { on } from "@ember/modifier";
import { action } from "@ember/object";
import { service } from "@ember/service";
import getURL from "discourse/lib/get-url";
import { i18n } from "discourse-i18n";

const STORE_KEY = "npn_photo_nudge_dismissed_at";
const DAY_MS = 24 * 60 * 60 * 1000;
// Discussions, so a member sees the photograph they just posted, and pages that
// ask for a photo or a place themselves or start with a form. `setup` and
// `submit` come from discourse-npn-submissions. Keep the same list in the place
// banner of discourse-npn-locations, or it takes this one's place on these pages.
const QUIET_PAGES = ["preferences", "setup", "submit", "topic"];

export function hasLetterAvatar(user) {
  return !!user?.avatar_template?.includes("letter_avatar");
}

export default class NpnPhotoNudge extends Component {
  @service currentUser;
  @service keyValueStore;
  @service router;
  @service siteSettings;

  @tracked dismissedAt = Number(this.keyValueStore.get(STORE_KEY)) || 0;

  get preferencesUrl() {
    return getURL(`/u/${this.currentUser.username_lower}/preferences/account`);
  }

  get onQuietPage() {
    return QUIET_PAGES.includes(this.router.currentRouteName?.split(".")[0]);
  }

  get shouldShow() {
    if (!this.siteSettings.npn_photo_nudge_enabled || !this.currentUser) {
      return false;
    }
    if (!hasLetterAvatar(this.currentUser) || this.onQuietPage) {
      return false;
    }
    const snoozeMs = this.siteSettings.npn_photo_nudge_snooze_days * DAY_MS;
    return Date.now() - this.dismissedAt > snoozeMs;
  }

  @action
  dismiss() {
    this.dismissedAt = Date.now();
    this.keyValueStore.set({ key: STORE_KEY, value: String(this.dismissedAt) });
  }

  <template>
    {{#if this.shouldShow}}
      <div class="npn-photo-nudge">
        <span class="npn-photo-nudge__message">
          {{i18n "npn_photo_nudge.message"}}
        </span>
        <a class="btn btn-primary btn-small" href={{this.preferencesUrl}}>
          {{i18n "npn_photo_nudge.add_photo"}}
        </a>
        <button
          class="btn btn-flat btn-small npn-photo-nudge__dismiss"
          type="button"
          {{on "click" this.dismiss}}
        >
          {{i18n "npn_photo_nudge.dismiss"}}
        </button>
      </div>
    {{/if}}
  </template>
}
