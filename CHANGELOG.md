# LockSmithPro - Changelog

## Version 1.1.4 - Settings and service fixes

- On WoW Forever, a single click places the caret in settings fields. Text selection uses Blizzard's default gray highlight.
- Keep the ad reminder above Saved ads and add a confirmation before deleting a saved ad. Deleting a preset leaves the current ad in place.
- Find joined advertisement channels by their game IDs so localized channel names work. The countdown follows the reminder timer, and a successful Yell restarts it.
- Allow recent trade partners to make another matching request while filtering out follow-up thank-you whispers. Expired invitations no longer block future auto-invites.
- Recognize supported boxes after unrelated item links and use a known box name when its trade item link is unavailable. Auto-marking reuses freed raid markers and respects existing markers.
- Refresh the Blizzard AddOns settings panel when opened, preserve deliberately blank messages, and confirm before resetting statistics. Handle incomplete older entries in Session History.

## Version 1.1.3 - Forever dashboard and service tracking

- Show elapsed session time and gold per hour on the Job Board and in `/ls stats`.
- Redesign the WoW Forever dashboard with a customer queue, invite and party status, and a compact Watch window.
- Add a WoW Forever Session view with recent session history, gold-per-hour charts, personal records, and location statistics.
- Add Services monitoring and advertisements on WoW Forever, including advertisements sent with `/ls ad`.
- Save and switch between advertisement messages and channel selections on WoW Forever.
- Capture the tip and full trade partner while the trade is open. On Forever, `/ls thank` opens a draft when the automatic thank-you cannot be submitted.

## Version 1.1.2 - Keyword auto-invites

- Fixed two-letter exclusions such as “AV” and “AB” hiding requests that contain ordinary words such as “have” or “available”. Standalone abbreviations still trigger the exclusion.
- Fixed matching requests appearing on the job board without an invite when the client restricts outgoing addon chat but permits party invitations. Combat, chat lockdown, group permissions and invite cooldowns still apply.

## Version 1.1.1 - Minimap and manual advertisements

- Use a clearer key icon with a native hover glow and aligned circular artwork.
- Keep the minimap button on the edge of resized, rectangular, square, and rounded-corner maps; preserve its saved angle.
- Clean up dragging when the button is hidden and handle temporarily unavailable map coordinates.
- Submit manually clicked advertisements through the native chat API without the background-automation preflight gate. Native client restrictions still apply; automatic replies retain their existing guards.
- Explain empty, overlong, unavailable-channel, and client-rejected advertisements separately.
- Add simulated regressions for minimap geometry, UI scale, manual sends, message length, and client rejection. Live in-game confirmation remains pending.

## Package 1.1.0-r1 - CurseForge packaging correction

- Correct changelog metadata nesting so CurseForge can package the 1.1.0 update.
- Addon functionality and in-game version remain 1.1.0.

## Version 1.1.0 - Current clients and bounded memory

- Target current Retail, Era, TBC Anniversary, MoP, and Forever clients with flavor manifests.
- Preserve Forever surnames and realm-qualified identities in all customer actions.
- Add optional phrase-triggered auto-invites with filtering, cooldowns and permission checks.
- Reuse job cards and animations; bound the board to 100 customers and expire stale jobs.
- Replace frame-based ad timers, remove unused mail tracking and bound transient caches.
- Handle restricted chat data, modern chat helpers and Forever skill lookups; unknown skill no longer means zero.
- Fix settings navigation and popup textures. Cancel old-session thank-you actions and retain the actual trade partner.
- Add Lua 5.1 regressions for five client profiles. Live client smoke testing remains required before publishing.

## Version 1.0.1 - Dashboard & Release Automation Update

### New Features
- Added CurseForge auto-packaging configuration via repository `.pkgmeta`
- Added one-command tag publishing script (`.build/push-release-tag.ps1`) for release/beta/alpha flows

### Improvements
- Simplified build tooling by removing legacy manual release/version scripts
- Updated release documentation to focus on webhook + tag-driven publishing

### Bug Fixes
- Persisted addon run state across sessions (`enabled` now updates on start/stop)
- Fixed dashboard ad timer controls to apply immediately when toggled or interval changes
- Fixed ad cooldown UI so it only updates after a successful advertisement send
- Normalized invite throttle keys to prevent `name` vs `name-realm` bypasses
- Updated TOC interface compatibility targets for Wrath/Cata support

---

## Version 1.0.0 - Initial Release

### New Features
- **Intelligent Chat Monitoring** - Automatic detection of lockpicking requests across Trade, General, LFG, and Whisper channels
- **Language-Independent Box Detection** - Recognizes all junkbox and lockbox types regardless of phrasing
- **Smart Skill Checking** - Only notifies for requests you can fulfill based on current skill level
- **Professional Advertisement System** - Customizable messages with raid icons, multi-channel broadcasting, and timer support
- **Automated Response System** - Automatic whispers for low skill situations and thank-you messages after tips
- **Advanced Earnings Tracking** - Automatic gold detection, box counting, job grouping, and session statistics
- **Smart Raid Markers** - Auto-mark self with Star and customers with unique raid icons
- **Professional Dashboard UI** - Persistent window with Job Board, Settings, and Statistics tabs
- **Notification Popups** - Beautiful WoW-style popups with player name, box type, and required skill
- **Minimap Button** - Draggable icon with multiple interaction modes
- **Session Ignore List** - Temporarily ignore spammy players
- **Include/Exclude Keyword Filters** - Customize what triggers notifications
- **Variable Substitution** - Use %CURRENT%, %REQUIRED%, and %TIP% in messages
- **Cross-Version Compatibility** - Works on Classic Era, TBC, Wrath, and Retail

### Technical Details
- Event-driven architecture for efficient chat monitoring
- Persistent data storage with SavedVariables
- Smart caching and message throttling
- Comprehensive database of all box types with skill requirements
- Automatic expansion detection

### Supported Boxes
- **Junkboxes (7 total)**: Battered (1), Worn (100), Sturdy (175), Heavy (250), Strong (300), Reinforced (350), Flame-Scarred (400)
- **Lockboxes (17 total)**: Strong Iron (125), Steel (175), Reinforced Steel (225), Mithril (225), Thorium (225), Eternium (225), Khorium (325), Froststeel (375), Titanium (400), Elementium (425), Ghost Iron (450), True Steel (500), Leystone (550), Barnacled (600), Synvir (SL), Oxxein (SL), Bismuth (80)
- **Locked Chests (2 total)**: Ironbound (175), Reinforced (250)
- **Expansion Detection**: Automatically shows only relevant boxes for Classic Era, TBC, Wrath, Cata, MoP, WoD, Legion, BFA, Shadowlands, Dragonflight, and War Within
- **Total Database**: 26 different box types across all WoW expansions

### Known Limitations
- Trade channel only works in capital cities
- Gold tracking only works from direct trades (not mail)
- Ad timer requires manual click to send (WoW chat protection)
- Jobs are grouped within 10-minute windows with same player

---
