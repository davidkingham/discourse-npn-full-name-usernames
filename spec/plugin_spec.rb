# frozen_string_literal: true

RSpec.describe DiscourseConnect do
  let(:secret) { "shjkfdhsfkjh" }

  before do
    SiteSetting.discourse_connect_url = "https://example.com/sso"
    SiteSetting.discourse_connect_secret = secret
    SiteSetting.enable_discourse_connect = true
    SiteSetting.max_username_length = 30
  end

  def sso_for(external_id:, username:, name:, email:)
    sso = DiscourseConnect.new(server_session: ServerSession.new("npn-spec"))
    sso.external_id = external_id
    sso.username = username
    sso.name = name
    sso.email = email
    sso
  end

  it "builds the username from the full name" do
    user =
      sso_for(
        external_id: "1",
        username: "David",
        name: "David Kingham",
        email: "a@example.com",
      ).lookup_or_create_user
    expect(user.username).to eq("David_Kingham")
  end

  it "adds a number for a duplicate name" do
    sso_for(
      external_id: "1",
      username: "David",
      name: "David Kingham",
      email: "a@example.com",
    ).lookup_or_create_user
    user =
      sso_for(
        external_id: "2",
        username: "David",
        name: "David Kingham",
        email: "b@example.com",
      ).lookup_or_create_user
    expect(user.username).to eq("David_Kingham1")
  end

  it "falls back to core behavior when there is only a first name" do
    user =
      sso_for(
        external_id: "3",
        username: "Cher",
        name: "Cher",
        email: "c@example.com",
      ).lookup_or_create_user
    expect(user.username).to eq("Cher")
  end

  it "does nothing when the setting is off" do
    SiteSetting.npn_full_name_usernames_enabled = false
    user =
      sso_for(
        external_id: "4",
        username: "David",
        name: "David Kingham",
        email: "d@example.com",
      ).lookup_or_create_user
    expect(user.username).to eq("David")
  end
end

RSpec.describe PostSerializer do
  fab!(:david) { Fabricate(:user, username: "David_Kingham", name: "David Kingham") }
  fab!(:post) { Fabricate(:post, raw: "Thanks @David_Kingham for the tip") }

  it "sends mentioned users with the post even when user status is off" do
    SiteSetting.enable_user_status = false
    SiteSetting.npn_mention_avatars_enabled = true

    json = PostSerializer.new(post, scope: Guardian.new, root: false).as_json
    expect(json[:mentioned_users].map { |u| u[:username] }).to contain_exactly("David_Kingham")
    expect(json[:mentioned_users].first[:avatar_template]).to be_present
  end

  it "leaves core behavior alone when turned off" do
    SiteSetting.enable_user_status = false
    SiteSetting.npn_mention_avatars_enabled = false

    json = PostSerializer.new(post, scope: Guardian.new, root: false).as_json
    expect(json).not_to have_key(:mentioned_users)
  end
end

RSpec.describe DiscourseConnect, "#change_external_attributes_and_override" do
  before do
    SiteSetting.discourse_connect_url = "https://example.com/sso"
    SiteSetting.discourse_connect_secret = "shjkfdhsfkjh"
    SiteSetting.enable_discourse_connect = true
    SiteSetting.auth_overrides_name = true
    SiteSetting.max_username_length = 30
  end

  def login(external_id:, name:, username: "Sarah", email: "s@example.com")
    sso = DiscourseConnect.new(server_session: ServerSession.new("npn-spec"))
    sso.external_id = external_id
    sso.username = username
    sso.name = name
    sso.email = email
    sso.lookup_or_create_user
  end

  it "renames the member when their name changes" do
    user = login(external_id: "10", name: "Sarah Jones")
    expect(user.username).to eq("Sarah_Jones")

    user = login(external_id: "10", name: "Sarah Miller")
    expect(user.reload.username).to eq("Sarah_Miller")
    expect(user.name).to eq("Sarah Miller")
  end

  it "leaves a username the member picked alone" do
    user = login(external_id: "11", name: "Sarah Jones", email: "t@example.com")
    UsernameChanger.change(user, "redrocksarah")

    user = login(external_id: "11", name: "Sarah Miller", email: "t@example.com")
    expect(user.reload.username).to eq("redrocksarah")
  end

  it "does nothing when the setting is off" do
    SiteSetting.npn_username_follows_name_changes = false
    login(external_id: "12", name: "Sarah Jones", email: "u@example.com")

    user = login(external_id: "12", name: "Sarah Miller", email: "u@example.com")
    expect(user.reload.username).to eq("Sarah_Jones")
  end
end
