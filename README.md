# ForeverQuestLog

Lists your current zone’s quests at the top. Other zones are collapsed by default.

Other zones are automatically expanded if they contain:

- Quests you can turn in here.
- Quests that start in your current zone (requires **QuestieDB**).

Within each zone, quests are listed in this order:

1. Quests you can turn in here.
2. Quests that start here.
3. All other quests.

You can still expand and collapse any zone manually.

## Turn-in reminders and quest counts

If you have quests to turn in when you enter a zone, a reminder tells you how many. Open your quest log with the key shown, click **Dismiss**, or leave the zone to clear it. The game’s map may count the whole zone, not just the town you’re in.

Each heading shows how many quests you have, even when collapsed. The green number tells you how many are ready to turn in anywhere.

## Quest chains (requires QuestieDB)

A chain icon and step count next to a quest title show that it’s part of a series. Select the quest and scroll to **Quest Chain** above **Rewards** to see the steps. A check mark means you’ve already turned in that quest.

A dungeon swirl means a later step leads to a known dungeon quest. Hover over the swirl to see the dungeon, quest name and number of steps ahead. In **Quest Chain** details, the swirl marks the steps that take you into a dungeon. A **suggested pickup** is an optional quest to look for at the same NPC, not a required step. Suggestions respect your level and class.

**Remaining XP** estimates how much XP you can still earn from the chain, including quests ready to turn in. Your level and bonuses can change the actual reward. The quest list counts steps up to a fork. In the details, each branch is indented under the quest that unlocks it. There’s no XP estimate for branching chains, unclear paths or missing reward data.

## Install

Extract the release ZIP into `Interface/AddOns` so that `ForeverQuestLog/ForeverQuestLog.toc` is directly inside `AddOns`. Restart WoW and make sure **ForeverQuestLog** is enabled.

If you use OneMoreQuest, turn off **Use OneMoreQuest's quest log**. ForeverQuestLog only changes the Blizzard quest log.

## Release

Run **Actions → Release → Run workflow** on GitHub. The workflow packages the addon using the run number as its version and publishes the ZIP to a GitHub release.
