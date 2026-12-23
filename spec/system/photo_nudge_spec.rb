# frozen_string_literal: true

RSpec.describe "Profile photo nudge" do
  fab!(:user)

  before do
    SiteSetting.external_system_avatars_enabled = true
    # Off when discourse-npn-locations is loaded too, for the stand-in below.
    if SiteSetting.respond_to?(:location_prompt_enabled=)
      SiteSetting.location_prompt_enabled = false
    end
    sign_in(user)
  end

  # Stands in for the banner of discourse-npn-locations.
  def add_request_for_a_place(classes)
    page.execute_script(<<~JS, classes)
      const place = document.createElement("div");
      place.className = arguments[0];
      place.textContent = "Connect with photographers near you";
      document.querySelector("#main-outlet").prepend(place);
    JS
  end

  it "waits while the request for a place is on the page" do
    visit("/latest")
    expect(page).to have_css(".npn-photo-nudge")

    add_request_for_a_place("set-location-prompt")
    expect(page).to have_css(".set-location-prompt")
    expect(page).to have_no_css(".npn-photo-nudge")

    page.execute_script("document.querySelector('.set-location-prompt').remove()")
    expect(page).to have_css(".npn-photo-nudge")
  end

  it "goes first when the request for a place yields" do
    visit("/latest")
    expect(page).to have_css(".npn-photo-nudge")

    add_request_for_a_place("set-location-prompt --yields")
    expect(page).to have_css(".npn-photo-nudge")
    expect(page).to have_no_css(".set-location-prompt")

    find(".npn-photo-nudge__dismiss").click
    expect(page).to have_css(".set-location-prompt")
  end
end
