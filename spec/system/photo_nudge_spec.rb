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

  it "waits while the request for a place is on the page" do
    visit("/latest")
    expect(page).to have_css(".npn-photo-nudge")

    # Stands in for the banner of discourse-npn-locations.
    page.execute_script(<<~JS)
      const place = document.createElement("div");
      place.className = "set-location-prompt";
      place.textContent = "Connect with photographers near you";
      document.querySelector("#main-outlet").prepend(place);
    JS
    expect(page).to have_css(".set-location-prompt")
    expect(page).to have_no_css(".npn-photo-nudge")

    page.execute_script("document.querySelector('.set-location-prompt').remove()")
    expect(page).to have_css(".npn-photo-nudge")
  end
end
