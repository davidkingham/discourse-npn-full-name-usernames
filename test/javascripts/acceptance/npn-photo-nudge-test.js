import { click, visit } from "@ember/test-helpers";
import { test } from "qunit";
import { acceptance } from "discourse/tests/helpers/qunit-helpers";

acceptance("NPN photo nudge, letter avatar", function (needs) {
  needs.user({
    avatar_template: "/letter_avatar_proxy/v4/letter/e/8c91f0/{size}.png",
  });
  needs.settings({
    npn_photo_nudge_enabled: true,
    npn_photo_nudge_snooze_days: 30,
  });

  test("shows the banner and hides it when closed", async function (assert) {
    await visit("/");
    assert.dom(".npn-photo-nudge").exists();

    await click(".npn-photo-nudge__dismiss");
    assert.dom(".npn-photo-nudge").doesNotExist();
  });
});

acceptance("NPN photo nudge, real photo", function (needs) {
  needs.user({
    avatar_template: "/user_avatar/localhost/eviltrout/{size}/5275_2.png",
  });
  needs.settings({ npn_photo_nudge_enabled: true });

  test("does not show the banner", async function (assert) {
    await visit("/");
    assert.dom(".npn-photo-nudge").doesNotExist();
  });
});
