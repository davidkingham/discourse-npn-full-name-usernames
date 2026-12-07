# frozen_string_literal: true

RSpec.describe NpnFullNameUsernames::NameRules do
  describe ".full_name_input" do
    it "joins the words of a full name with underscores" do
      expect(described_class.full_name_input(" David  Kingham ")).to eq("David_Kingham")
      expect(described_class.full_name_input("Mary Ann Smith")).to eq("Mary_Ann_Smith")
    end

    it "returns nil for a first name only" do
      expect(described_class.full_name_input("David")).to be_nil
      expect(described_class.full_name_input("")).to be_nil
      expect(described_class.full_name_input(nil)).to be_nil
    end
  end

  describe ".first_name_default?" do
    it "matches the first name with or without a number" do
      expect(described_class.first_name_default?("david", "David Kingham")).to eq(true)
      expect(described_class.first_name_default?("David12", "David Kingham")).to eq(true)
      expect(described_class.first_name_default?("Jose", "José Garcia")).to eq(true)
    end

    it "matches the username Memberful sent" do
      expect(described_class.first_name_default?("Dave2", "David Kingham", "Dave")).to eq(true)
    end

    it "leaves usernames members picked themselves alone" do
      expect(described_class.first_name_default?("davidkingham", "David Kingham")).to eq(false)
      expect(described_class.first_name_default?("David_Kingham", "David Kingham")).to eq(false)
      expect(described_class.first_name_default?("redrockdave", "David Kingham")).to eq(false)
    end
  end
end
