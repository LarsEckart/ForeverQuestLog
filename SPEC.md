# ForeverQuestLog v0.3

## Purpose and scope

Use the Blizzard map-attached quest log on WoW Forever (interface 16001). Each time the log opens, put the player's current zone group at the top and expand it. Also expand groups with quests ready to turn in in the player's zone, and put those quests first within their original groups. With optional QuestieDB, also expand groups with local NPC or object starters. Within each group show local turn-ins, then local starts, then other quests, preserving order within each tier. Keep remaining groups in Blizzard order and fold unmatched groups. Use the player's location, not the zone currently displayed on the map.

These are opening defaults: clicking headers still works normally until the log is closed and reopened. Search and special sections keep their Blizzard behavior. Show a right-aligned summary on each standard header, expanded or folded: green `1 ready` followed by ` · 2 quests`, or just the total when none are ready. Count all ready quests in that group regardless of turn-in location. No new settings, saved variables, tracker changes, or required dependencies. Does not modify OneMoreQuest's replacement log; turn off its **Use OneMoreQuest's quest log** option to use ForeverQuestLog alongside it.

## Zone-entry reminder

Help players notice local hand-ins without opening the log. On a change of zone, show a persistent ForeverErrands-style card with the number of local turn-ins, only if positive. Position it below the errands card. Show the player's quest log binding if assigned, rather than calling a Lua map opener that can taint Blizzard's map pins. Offer Dismiss; clear it when the log opens or the zone changes. Stay silent on login, reload and subzone changes. No errand creation, quest list, settings or new dependencies. Coalesce zone and world entry events, compare the player's real zone, and reuse the opening scan without changing the quest log.

Check with the log closed: enter a zone with one or multiple local turn-ins, compare the count with the log, move between subzones, then leave and return. Test the quest log binding, Dismiss and leaving without dismissing. Open the world map in combat after using the binding and check for blocked actions. Expect one card per visit and none after all local quests are handed in.

## Optional quest chains

With QuestieDB enabled, show a chain icon and position/length beside quest titles. Add a collapsible Quest Chain section before the stock rewards in map quest details. Mark turned-in, selected and upcoming steps. Display remaining XP including the selected quest and any ready but unsubmitted quests. Prefer live rewards, label database estimates, and omit the total for missing data or ambiguous branches. No gold, diagram or standalone indicators.

Build a cached bidirectional prerequisite index in batches on first use. Keep list counts on unambiguous segments. In details, follow all forward branches from the known start, indent each branch and its continuation, and show each quest only once across merges and cycles. Do not infer missing predecessors or total branched XP. Keep current and completed markers tied to quest IDs. Check The Forgotten Pools shows both Hamuul and Mura after Altered Beings, with Nara and the marked Leaders of the Fang under Hamuul. Switch back to a linear quest to check spacing and rewards. Reuse row labels and detail controls, refreshing completion and XP from current data. Leave the stock log intact without QuestieDB.

## Dungeon leads

Mark prerequisites of upcoming dungeon quests with Blizzard's Dungeon swirl beside the chain count. Hover to see the nearest dungeon, quest and distance, including ties. Keep forks available for this search without changing chain counts or XP. Search forward on demand, cache results and stop cycles. Match reviewed QuestieDB dungeon steps rather than treating every delivery in a dungeon category as a visit. Include the 47 additional objectives verified against ForeverDungeonJournal, including class and outdoor-zone entries. Use the journal only for development checks, not at runtime. In the quest list, mark only future leads. In Quest Chain details, use the same swirl inline on each reviewed dungeon step itself, including completed and current steps. Preserve the check marks, selection arrow, and XP calculation. Keep one reviewed list of manual connections. Fill missing journal links for The Missing Kor'kron, Blood and Thunder and Wildeyes. Show guide-only pickups as labeled forward branches, including Forsaken Duties → Rear Guard Patrol. Do not infer prerequisites from shared NPCs, replace QuestieDB links or change the database. Respect the pickup's minimum level and class; recheck on level changes. Check Graverobbers, both Rog'mar pickups, the existing Stealing Knowledge fork, and The People's Militia before and after level 14. No raid markers, new dependencies or settings.

Check Testing the Wells → Destruction in Deadmines (6 steps), the Defias escort (two leads), The Forgotten Pools → Leaders of the Fang (5 steps), and Screecher Spirits → Zul'Farrak then The Ancient Egg → Sunken Temple. Verify the swirl disappears on the last step, row reuse clears tooltips and clicking still opens details.

## Implementation

Only on opening, map QuestieDB starter spawn areas to player zone maps using its ZoneDB mappings and overrides. Match possible starters, not actual acceptance history. Do not infer starts from item drops, duplicate quests, or include starts in reminders. Missing data leaves existing behavior intact.

On opening, match a standard header against localized player zone names. For quests ready to turn in, check Blizzard's destination map (not a travel waypoint) or a local quest pin if the destination doesn't establish a match. Match the zone map or its submaps; if Blizzard supplies only the larger zone, the result can't distinguish neighborhoods within it. Skip quests with no usable location. Use Blizzard's expand/collapse APIs once per opening and scroll to the top. Reapply only visual ordering after Blizzard redraws; leave quest log indices, search result ordering, and manual folding choices alone. On stock list redraws, tally non-hidden, non-task quests by header index from the full quest log, not the visible rows. Reuse a native font string per header and clear summaries during search. No polling.

## In-game checks

- With QuestieDB, open in Tanaris with Consolation Prize (95472). Riverglades should expand with the quest below any local turn-ins but above unrelated quests. Confirm no extra turn-in reminder, then check Riverglades and an unrelated zone.
- With QuestieDB, check Cherry for Your Thoughts? shows 3/4, two checks, the selected step and one upcoming step. Expect about 5,450 XP at full base rewards. Check ready vs. turned in, folding, long names, search, changing selection and a standalone quest. Confirm stock rewards remain reachable.
- Check missing XP and branches have no total. Disable QuestieDB and verify the original workflows below.

1. In a zone with accepted quests, open the stock quest log. Confirm that zone is expanded and first, and the other standard headers are folded in their stock order.
2. Expand another group, open a quest and return to the list, and try the search box. Confirm the usual controls still work and the opening defaults are not reapplied until the next open.
3. With The Big Payback ready to turn in, open the log at Booty Bay. Check that Riverglades is expanded and The Big Payback is its first quest, even if there's no Booty Bay header. Another ready quest with a destination in a different zone should not get this treatment.
4. Close the log, enter another zone with quests, and reopen it. Confirm the new zone is first. Repeat somewhere with neither a matching header nor a local turn-in; all standard groups should open folded in Blizzard order. Manually expand one and verify it stays open until the log is closed and reopened.
5. Pan the world map to another zone; confirm this doesn't change which group is first. Check with quest objectives in the log enabled as well as disabled.
6. Compare counts while folding and expanding groups, including a long zone title. Check singular/plural totals, remote turn-ins, completing a quest, and turning it in. Confirm zero ready is omitted and search has no stale summaries.
