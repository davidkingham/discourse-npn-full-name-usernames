import { visit } from "@ember/test-helpers";
import { test } from "qunit";
import { cloneJSON } from "discourse/lib/object";
import topicFixtures from "discourse/tests/fixtures/topic";
import { acceptance } from "discourse/tests/helpers/qunit-helpers";

function topicWithMention(server, helper) {
  server.get("/t/280.json", () => {
    const topic = cloneJSON(topicFixtures["/t/280/1.json"]);
    topic.post_stream.posts[0].cooked =
      '<p>Thanks <a class="mention" href="/u/david_kingham">@David_Kingham</a>!</p>';
    topic.post_stream.posts[0].mentioned_users = [
      {
        id: 99,
        username: "David_Kingham",
        name: "David Kingham",
        avatar_template: "/letter_avatar_proxy/v4/letter/d/{size}.png",
      },
    ];
    return helper.response(topic);
  });
}

acceptance("NPN mention avatars", function (needs) {
  needs.settings({ npn_mention_avatars_enabled: true });
  needs.pretender(topicWithMention);

  test("adds the avatar and keeps the username", async function (assert) {
    await visit("/t/internationalization-localization/280");

    assert.dom("a.mention.npn-mention span.npn-mention-avatar").exists();
    assert.dom("a.mention.npn-mention").includesText("@David_Kingham");
  });
});

acceptance("NPN mention avatars after a rename", function (needs) {
  needs.settings({ npn_mention_avatars_enabled: true });
  needs.pretender((server, helper) => {
    server.get("/t/280.json", () => {
      const topic = cloneJSON(topicFixtures["/t/280/1.json"]);
      topic.post_stream.posts[0].cooked =
        '<p><a class="mention" href="/u/David_Kingham">@David_Kingham</a> hi</p>';
      topic.post_stream.posts[0].mentioned_users = [
        {
          id: 99,
          username: "David_Kingham",
          name: "David Kingham",
          avatar_template: "/letter_avatar_proxy/v4/letter/d/{size}.png",
        },
      ];
      return helper.response(topic);
    });
  });

  test("matches a mention link with capitals", async function (assert) {
    await visit("/t/internationalization-localization/280");

    assert.dom("a.mention.npn-mention span.npn-mention-avatar").exists();
  });
});

acceptance("NPN mention avatars with full names", function (needs) {
  needs.settings({
    npn_mention_avatars_enabled: true,
    npn_mention_show_full_name: true,
  });
  needs.pretender(topicWithMention);

  test("shows the full name", async function (assert) {
    await visit("/t/internationalization-localization/280");

    assert.dom("a.mention.npn-mention").hasText("David Kingham");
    assert.dom("a.mention.npn-mention").hasAttribute("title", "@David_Kingham");
  });
});
