# ForeverQuestLog

A small addon for WoW Forever that organizes the Blizzard quest log when you open it.

- Enter a zone with local turn-ins and a reminder shows how many are ready. Use the displayed quest log key or click **Dismiss**. There's no timer; leaving the zone also clears it.
- Each standard header shows the quest total and, in green, how many are ready to turn in anywhere, even when folded.
- Your current zone is expanded and shown first.
- Groups with quests ready to turn in locally also expand, with those quests first in their own group.
- With **QuestieDB**, groups also expand for quests offered by an NPC or object in your zone. These appear after local turn-ins and before other quests. This uses known starter locations, not where you personally accepted the quest.
- Other groups stay folded in Blizzard's order. You can still expand them manually.

Turn-in matching uses the game's map data, which may identify the larger zone rather than a specific town.

## Quest chains

Enable **QuestieDB** for a chain icon and step count beside quest titles. Select a quest and scroll down to **Quest Chain** above Rewards. Click the heading to fold or expand the steps. A check means turned in, not just ready.

Remaining XP includes every unsubmitted step. An estimate uses QuestieDB base rewards, which may differ with level or bonuses. At a fork or merge, only the known path is shown. Ambiguous paths and missing rewards have no XP total. The first open may take a moment to populate indicators.

## Install

Extract the release ZIP into `Interface/AddOns` so that `ForeverQuestLog/ForeverQuestLog.toc` is directly inside `AddOns`. Restart WoW and make sure **ForeverQuestLog** is enabled.

If you use OneMoreQuest, turn off **Use OneMoreQuest's quest log**. ForeverQuestLog only changes the Blizzard quest log.

## Release

Run **Actions → Release → Run workflow** on GitHub. The workflow packages the addon using the run number as its version and publishes the ZIP to a GitHub release.
