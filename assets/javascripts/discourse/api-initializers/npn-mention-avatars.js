import { apiInitializer } from "discourse/lib/api";
import getURL, { getURLWithCDN } from "discourse/lib/get-url";

const AVATAR_CLASS = "npn-mention-avatar";

function avatarSrc(template) {
  return getURLWithCDN(template.replace("{size}", "48"));
}

function decorateMention(mention, user, showFullName) {
  if (mention.querySelector(`.${AVATAR_CLASS}`)) {
    return;
  }

  const img = document.createElement("img");
  img.className = `avatar ${AVATAR_CLASS}`;
  img.src = avatarSrc(user.avatar_template);
  img.width = 20;
  img.height = 20;
  img.alt = "";
  img.loading = "lazy";
  mention.prepend(img);
  mention.classList.add("npn-mention");

  if (showFullName && user.name) {
    // Replace only the "@username" text so core's user status badge stays.
    const textNode = [...mention.childNodes].find(
      (node) =>
        node.nodeType === Node.TEXT_NODE &&
        node.textContent.trim().startsWith("@")
    );
    if (textNode) {
      textNode.textContent = user.name;
      mention.title = `@${user.username}`;
    }
  }
}

export default apiInitializer((api) => {
  const siteSettings = api.container.lookup("service:site-settings");
  if (!siteSettings.npn_mention_avatars_enabled) {
    return;
  }

  api.decorateCookedElement(
    (element, helper) => {
      const users = helper?.getModel?.()?.mentioned_users;
      if (!users?.length) {
        return;
      }

      const mentions = [...element.querySelectorAll("a.mention")];
      if (!mentions.length) {
        return;
      }

      users.forEach((user) => {
        if (!user?.username || !user.avatar_template) {
          return;
        }
        const href = getURL(`/u/${user.username.toLowerCase()}`);
        mentions
          .filter((m) => m.getAttribute("href") === href)
          .forEach((m) =>
            decorateMention(m, user, siteSettings.npn_mention_show_full_name)
          );
      });
    },
    { id: "npn-mention-avatars" }
  );
});
