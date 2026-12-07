# frozen_string_literal: true

require "csv"

# Rename existing Memberful members whose username is still just their first
# name to a First_Last username.
#
#   Preview (changes nothing):
#     rake npn_usernames:preview
#   Rename a small test batch, then everyone:
#     CONFIRM=yes LIMIT=5 rake npn_usernames:apply
#     CONFIRM=yes rake npn_usernames:apply
#
# Optional: INCLUDE_STAFF=1 to also rename admins and moderators.
# Oldest accounts are processed first, so they get the name without a number.

module NpnUsernameRename
  def self.out_dir
    File.directory?("/shared") ? "/shared" : Rails.root.join("tmp").to_s
  end

  def self.candidates
    scope =
      User
        .real
        .where(staged: false)
        .joins(:single_sign_on_record)
        .includes(:single_sign_on_record)
        .where("users.name LIKE '% %'")
        .order(:id)
    scope = scope.where(admin: false, moderator: false) unless ENV["INCLUDE_STAFF"] == "1"
    scope
  end

  # Yields [user, new_username] for every member who should be renamed.
  def self.each_rename(limit: nil)
    count = 0
    candidates.find_each do |user|
      break if limit && count >= limit

      external = user.single_sign_on_record&.external_username
      unless NpnFullNameUsernames::NameRules.first_name_default?(user.username, user.name, external)
        next
      end

      input = NpnFullNameUsernames::NameRules.full_name_input(user.name)
      next if input.blank?

      new_username =
        UserNameSuggester.suggest(input, current_username: user.username, skip_watched_words: true)
      next if new_username.blank? || user.username_equals_to?(new_username)

      count += 1
      yield user, new_username
    end
  end

  def self.check_settings
    if SiteSetting.max_username_length < 25
      puts "WARNING: max_username_length is #{SiteSetting.max_username_length}. Long names will be cut short."
      puts "         Raise it to about 30 first: SiteSetting.max_username_length = 30"
    end
    if SiteSetting.auth_overrides_username
      puts "WARNING: auth_overrides_username is on. Memberful will set first-name usernames back on the next login."
      puts "         Turn it off first."
    end
  end
end

namespace :npn_usernames do
  desc "List the First_Last renames that would happen. Changes nothing."
  task preview: :environment do
    NpnUsernameRename.check_settings
    path = File.join(NpnUsernameRename.out_dir, "npn_username_preview.csv")
    total = 0
    CSV.open(path, "w") do |csv|
      csv << %w[user_id name old_username new_username post_count]
      NpnUsernameRename.each_rename do |user, new_username|
        # Note: preview can't see collisions between two renames in the same
        # run, so the apply step may add a number the preview didn't show.
        csv << [user.id, user.name, user.username, new_username, user.post_count]
        total += 1
      end
    end
    puts "#{total} members would be renamed. Full list: #{path}"
  end

  desc "Rename members to First_Last. Needs CONFIRM=yes. Optional LIMIT=n."
  task apply: :environment do
    abort "Run the preview first, then add CONFIRM=yes to rename." unless ENV["CONFIRM"] == "yes"
    NpnUsernameRename.check_settings
    abort "Stopping because auth_overrides_username is on." if SiteSetting.auth_overrides_username

    limit = ENV["LIMIT"].presence&.to_i
    path =
      File.join(
        NpnUsernameRename.out_dir,
        "npn_username_renames_#{Time.now.strftime("%Y%m%d_%H%M%S")}.csv",
      )
    renamed = 0
    failed = 0

    CSV.open(path, "w") do |csv|
      csv << %w[user_id name old_username new_username result]
      NpnUsernameRename.each_rename(limit: limit) do |user, new_username|
        old_username = user.username
        # Logs each change in the staff action log and queues the background
        # job that updates old @mentions and quotes.
        ok = UsernameChanger.change(user, new_username, Discourse.system_user)
        csv << [user.id, user.name, old_username, new_username, ok ? "renamed" : "failed"]
        csv.flush
        ok ? renamed += 1 : failed += 1
        puts "#{old_username} -> #{new_username}#{ok ? "" : " (FAILED)"}"
      end
    end

    puts "Renamed #{renamed}, failed #{failed}. Log: #{path}"
  end
end
