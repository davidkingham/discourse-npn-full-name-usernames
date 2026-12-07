# frozen_string_literal: true

# Plain Ruby with no Discourse dependencies, so it can be tested on its own.
module NpnFullNameUsernames
  module NameRules
    # "David  Kingham " -> "David_Kingham". Returns nil unless the name has at
    # least two words, so first-name-only members fall back to core behavior.
    # Discourse's UserNameSuggester does the rest of the cleanup (accents,
    # apostrophes, length).
    def self.full_name_input(name)
      words = name.to_s.strip.split(/\s+/)
      return nil if words.size < 2
      words.join("_")
    end

    # True when the username is still the Memberful default: the member's
    # first name (or the SSO username Memberful sent), optionally followed by
    # digits, e.g. "david", "David3". Comparison ignores case and treats
    # anything that isn't a letter or digit as an underscore, like Discourse.
    def self.first_name_default?(username, name, external_username = nil)
      return false if username.to_s.empty?

      bases = [name.to_s.strip.split(/\s+/).first, external_username].compact
      bases = bases.map { |b| normalize(b) }.reject(&:empty?).uniq
      user = normalize(username)

      bases.any? { |base| user.match?(/\A#{Regexp.escape(base)}\d*\z/) }
    end

    # True when the username was built from this full name, optionally with a
    # number on the end, e.g. "David_Kingham" or "david_kingham2" for
    # "David Kingham". Used to decide whether a name change should carry over.
    def self.follows_full_name?(username, name)
      input = full_name_input(name)
      return false if input.nil? || username.to_s.empty?

      base = normalize(input)
      return false if base.empty?

      normalize(username).match?(/\A#{Regexp.escape(base)}\d*\z/)
    end

    def self.normalize(value)
      value
        .to_s
        .unicode_normalize(:nfkd)
        .gsub(/\p{Mn}/, "")
        .downcase
        .gsub(/[^a-z0-9]+/, "_")
        .gsub(/\A_+|_+\z/, "")
    end
  end
end
