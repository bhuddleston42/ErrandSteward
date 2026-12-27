-- Generated from CHANGELOG.md by tools/release-notes.cjs --write.
local addon, ns = ...
local notes = {
    {"version", "0.1.1"},
    {"heading", "Fixed"},
    {"item", "Fixed repeated pauses in town when Bag Steward refreshed unchanged advice. Mailbox suggestions now update once when a delivery changes."},
    {"version", "0.1.0"},
    {"heading", "New"},
    {"item", "See nearby repairs, supplies, profession training and mail while you're in town."},
    {"item", "Choose Show me around to get directions to the next nearby stop as you finish each errand. Skip a stop to leave it for later."},
    {"item", "Click an errand for directions with Guide Steward, Zygor, Shortest Path Forever or the built-in panel."},
    {"item", "Add personal reminders and shopping targets, or see material needs from Profession Steward and sale suggestions from Bag Steward."},
    {"item", "See outgoing deliveries from Mail Steward and use Alt Steward’s bank counts to plan withdrawals for open orders."},
    {"item", "Dismiss the list for this visit and let completed errands drop off automatically."},
}
function ns.ShowWhatsNew()
    LibStub("StewardProfiles-1.0"):ShowNews(addon, "Errand Steward", notes)
end
