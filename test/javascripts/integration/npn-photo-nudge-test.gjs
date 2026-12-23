import { getOwner } from "@ember/owner";
import { render } from "@ember/test-helpers";
import { module, test } from "qunit";
import sinon from "sinon";
import { setupRenderingTest } from "discourse/tests/helpers/component-test";
import NpnPhotoNudge from "discourse/plugins/discourse-npn-full-name-usernames/discourse/components/npn-photo-nudge";

module("Integration | Component | NpnPhotoNudge", function (hooks) {
  setupRenderingTest(hooks);

  hooks.beforeEach(function () {
    this.siteSettings.npn_photo_nudge_enabled = true;
    this.siteSettings.npn_photo_nudge_snooze_days = 30;
    this.currentUser.avatar_template =
      "/letter_avatar_proxy/v4/letter/e/8c91f0/{size}.png";
    this.router = getOwner(this).lookup("service:router");
  });

  test("shows in a topic list, but not in discussions or on pages with a form", async function (assert) {
    const route = sinon.stub(this.router, "currentRouteName");

    route.value("discovery.latest");
    await render(<template><NpnPhotoNudge /></template>);
    assert.dom(".npn-photo-nudge").exists();

    for (const name of [
      "topic.fromParams",
      "topic.fromParamsNear",
      "setup",
      "submit",
      "preferences.account",
    ]) {
      route.value(name);
      await render(<template><NpnPhotoNudge /></template>);
      assert.dom(".npn-photo-nudge").doesNotExist(name);
    }
  });
});
