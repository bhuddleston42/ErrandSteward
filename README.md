# Errand Steward

**Walk into town and see what you came for.** Errand Steward turns repairs, low supplies, new mail and profession training into a nearby checklist in WoW Forever. Click a stop for directions or choose **Show me around** to get the next stop as you finish each errand.

![Errand Steward in Stormwind with new mail, a delivery for Bardun and two bank withdrawals for Baravelle](https://raw.githubusercontent.com/bhuddleston42/ErrandSteward/main/assets/stormwind.png)

*One trip through Stormwind. Pick up the mail, send Bardun eight Small Eggs, then collect four Linen Cloth and three Wool Cloth for Baravelle.*

## Put your alts on the same shopping list

Errand Steward works on its own. Add the Stewards you use and the list starts answering questions about your other characters, too.

- **Who needs this?** [Mail Steward](https://www.curseforge.com/wow/addons/mail-steward) groups outgoing stacks by recipient. Hover a delivery for the items and reasons. Uncheck a stack in Mail Steward to drop it from the suggestion.
- **Bank or auction house?** For an open mail order, [Alt Steward](https://www.curseforge.com/wow/addons/alt-steward) supplies your last bank count. Withdraw what you have, shop for the shortfall on shopping orders and get directions to a mailbox when the items are in your bags.
- **What can I sell?** [Bag Steward](https://www.curseforge.com/wow/addons/bag-steward) groups stacks for the vendor, auction house and bank. Hover the row to see the stacks. A stack already routed for delivery stays off the sale list.
- **How much do I need?** [Profession Steward](https://www.curseforge.com/wow/addons/profession-steward) brings in materials for your current crafting step. Items in your bags and outstanding material requests reduce the amount on your shopping list.
- **Where can I restock?** [Macro Steward](https://www.curseforge.com/wow/addons/macro-steward) can identify the food or drink your kit uses. [Guide Steward](https://www.curseforge.com/wow/addons/guide-steward) can direct you to a service when you click a stop.

You decide what to buy, sell, withdraw and send.

**Skip** leaves the errand on your list for later. **Stop tour** ends directions. Click any single row for a one-off trip instead. You can follow the built-in directions or use the Zygor or Shortest Path Forever arrow.

## Getting started

Install Errand Steward for WoW Forever. No other addon is required. Open **Options → AddOns → Errand Steward** or use the addon compartment. Drag the panel to move it. Use the mouse wheel to browse longer lists.

- **While you're here** shows useful stops in friendly capitals, recognized settlements and rest areas. You can also spot a service within 80 yards while passing through. Automatic reminders hide in combat, on taxis and in instances.
- **All errands** opens the full list anywhere. Hover a row for the reason and destination. **Dismiss** quiets the panel for this visit.
- **My errands** lets you choose a stop and type a reminder. Mark it **Done** when finished. Drag a bag item into the box or select **Shopping** and enter an item ID or link. Set the total you want to carry. If you want 20 and have 8, the list asks for 12.
- **Settings** lets you switch reminders on or off, change the repair and supply thresholds, choose an arrow, reset the window or manage profiles. Lists and learned locations stay with each character.

Errand Steward starts with the lowest durability of your equipped items, food and drink in your bags, new mail and eligible profession rank training in the six capitals. By default it suggests repairs at 40% and restocking below three. It remembers where you used a mailbox, bank, auction house or town vendor. It never buys, sells, withdraws or sends anything.

## Click for directions

**Show me around** starts with the closest known stop on your list. The **Now** label marks your current errand. When it clears, the tour checks your current position and picks the next nearby stop with a known location. Right-click a personal reminder to mark it done. If you decide to keep some of your suggested vendor stacks, choose **Skip** to move on.

**Auto** can use Guide Steward's service search for individual clicks. Tours use direct waypoints. You can pick **Zygor**, **SPF** or **Panel** yourself. Zygor Guide Viewer works independently with its arrow enabled. The panel can show coordinates and a compass direction on its own. Use **Stop directions** for a single stop. Guide Steward manages its own search detours.

**Route preview** highlights errands within 100 yards of a Zygor or SPF destination. Previewing a stop leaves your arrow alone. Distances are straight-line estimates. Approximate capital locations are marked with ~. For more coverage, enable QuestieDB or use SPF's nearby catalogue. When a location is unknown the panel says so. A known seller may be out of stock.

## What's a broker?

A broker puts a small readout on a bar. Pick **Errand Steward** in **Ellesmere UI → Data Bars → Broker Plugin** or a **Daylight → Info Panel → Data Texts** slot. Broker Steward, Titan Panel and Bazooka can also display it. The two numbers show nearby or upcoming errands and the full count. Left-click to open the list or right-click for settings.

Shortcuts include `/errands`, `/errands add`, `/errands settings` and `/errands stop`.

## UI support

The panel, Profiles and What's New use Daylight, Ellesmere UI or ForeverForge UI styling when available. On the standard Blizzard UI they use familiar WoW controls.

## Report an issue

[Report an issue on GitHub](https://github.com/bhuddleston42/ErrandSteward/issues). Include your addon version, what you did, and what happened. Remove personal details from screenshots and error messages.

## Credits

Thanks to the Questie and QuestieDB contributors for service locations, SkillUpForever and What's Training? for profession data, and the authors of LibStub, CallbackHandler and LibDataBroker. See DATA-CREDITS.txt and LICENSE.txt.
