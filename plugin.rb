# frozen_string_literal: true
# name: discourse-npn-full-name-usernames
# about: First_Last usernames for Memberful members, avatars in @mentions, and a profile photo nudge
# version: 0.3.2
# authors: David Kingham
# url: https://github.com/davidkingham/discourse-npn-full-name-usernames

enabled_site_setting :npn_full_name_usernames_enabled

module ::NpnFullNameUsernames
  PLUGIN_NAME = "discourse-npn-full-name-usernames"
end

require_relative "lib/npn_full_name_usernames/name_rules"

register_asset "stylesheets/common/npn-mentions.scss"

after_initialize do
  module ::NpnFullNameUsernames
    module DiscourseConnectExtension
      private

      # Memberful sends only the first name as the SSO username, and core tries
      # that before the full name. When the member has a full name, build the
      # username from it instead. Duplicates get Discourse's usual number
      # suffix (David_Kingham, David_Kingham1, ...).
      def resolve_username
        return super unless SiteSetting.npn_full_name_usernames_enabled

        input = NpnFullNameUsernames::NameRules.full_name_input(name)
        return super if input.blank?

        UserNameSuggester.suggest(input, username, skip_watched_words: true) || super
      end

      # Runs on every Memberful login for existing members. If their name
      # changed in Memberful (auth_overrides_name copies it over) and their
      # username was built from the old name, rename them to match the new one.
      # Members who picked their own username are left alone.
      def change_external_attributes_and_override(sso_record, user)
        old_name = user.name
        result = super

        if SiteSetting.npn_full_name_usernames_enabled &&
             SiteSetting.npn_username_follows_name_changes && user.persisted? &&
             user.name.present? && user.name != old_name &&
             NpnFullNameUsernames::NameRules.follows_full_name?(user.username, old_name)
          input = NpnFullNameUsernames::NameRules.full_name_input(user.name)
          if input.present?
            new_username =
              UserNameSuggester.suggest(
                input,
                current_username: user.username,
                skip_watched_words: true,
              )
            if new_username.present? && !user.username_equals_to?(new_username)
              UsernameChanger.change(user, new_username, Discourse.system_user)
            end
          end
        end

        result
      end
    end
  end

  module ::NpnFullNameUsernames
    # Core only sends mentioned users (with their avatars) when user status is
    # on. The mention avatars need them either way. TopicView already loads
    # them for the whole page in one query.
    module PostSerializerExtension
      def include_mentioned_users?
        SiteSetting.npn_mention_avatars_enabled || super
      end
    end
  end

  reloadable_patch do
    DiscourseConnect.prepend(NpnFullNameUsernames::DiscourseConnectExtension)
    PostSerializer.prepend(NpnFullNameUsernames::PostSerializerExtension)
  end
end
