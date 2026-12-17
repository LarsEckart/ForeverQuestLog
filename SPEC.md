# ForeverQuestLog v0.2

## Purpose and scope

Use the Blizzard map-attached quest log on WoW Forever (interface 16001). Each time the log opens, put the player's current zone group at the top and expand it. Also expand groups with quests ready to turn in in the player's zone, and put those quests first within their original groups. Keep all other groups in Blizzard order and fold groups with neither match. If there's no current-zone group and no local turn-in, leave the log alone. Use the player's location, not the zone currently displayed on the map.

These are opening defaults: clicking headers still works normally until the log is closed and reopened. Search, quest details, and special sections such as campaign headers keep their Blizzard behavior. No new UI, settings, saved variables, quest tracker changes, or addon dependencies. Does not modify OneMoreQuest's replacement log; turn off its **Use OneMoreQuest's quest log** option to use ForeverQuestLog alongside it.

## Implementation

On opening, match a standard header against localized player zone names. For quests ready to turn in, check Blizzard's destination map (not a travel waypoint) or a local quest pin if the destination doesn't establish a match. Match the zone map or its submaps; if Blizzard supplies only the larger zone, the result can't distinguish neighborhoods within it. Skip quests with no usable location. Use Blizzard's expand/collapse APIs once per opening and scroll to the top. Reapply only visual ordering after Blizzard redraws; leave quest log indices, search result ordering, and manual folding choices alone. No polling.

## In-game checks

1. In a zone with accepted quests, open the stock quest log. Confirm that zone is expanded and first, and the other standard headers are folded in their stock order.
2. Expand another group, open a quest and return to the list, and try the search box. Confirm the usual controls still work and the opening defaults are not reapplied until the next open.
3. With The Big Payback ready to turn in, open the log at Booty Bay. Check that Riverglades is expanded and The Big Payback is its first quest, even if there's no Booty Bay header. Another ready quest with a destination in a different zone should not get this treatment.
4. Close the log, enter another zone with quests, and reopen it. Confirm the new zone is first. Repeat somewhere with neither a matching header nor a local turn-in; the addon should leave the log alone.
5. Pan the world map to another zone; confirm this doesn't change which group is first. Check with quest objectives in the log enabled as well as disabled.
