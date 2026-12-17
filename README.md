# ForeverQuestLog

A small addon for WoW Forever that organizes the Blizzard quest log when you open it.

- Each standard header shows the quest total and, in green, how many are ready to turn in anywhere, even when folded.
- Your current zone is expanded and shown first.
- Groups with quests ready to turn in locally also expand, with those quests first in their own group.
- Other groups stay folded in Blizzard's order. You can still expand them manually.

Turn-in matching uses the game's map data, which may identify the larger zone rather than a specific town.

## Install

Extract the release ZIP into `Interface/AddOns` so that `ForeverQuestLog/ForeverQuestLog.toc` is directly inside `AddOns`. Restart WoW and make sure **ForeverQuestLog** is enabled.

If you use OneMoreQuest, turn off **Use OneMoreQuest's quest log**. ForeverQuestLog only changes the Blizzard quest log.

## Release

Run **Actions → Release → Run workflow** on GitHub. The workflow packages the addon using the run number as its version and publishes the ZIP to a GitHub release.
