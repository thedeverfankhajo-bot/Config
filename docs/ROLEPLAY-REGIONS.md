# Roleplay region protection

The Roleplay backend installs the approved PocketMine API 5 release of WorldGuardPlugin 3.0.2. Its PHAR is pinned by SHA-256 in `config/plugins/manifest.yml` and downloaded by both installers. The plugin is deliberately scoped to Roleplay; NetworkSuite already protects the Lobby spawn and blocks unauthenticated movement and actions there.

## Permissions

The plugin's management permission is `WorldGuardPlugin.permission`. The RankSystem Admin rank receives it, and Owner inherits Admin. Do not grant this permission to regular players.

## Create a protected spawn or staff area

1. Join the Roleplay server as a trusted Admin/Owner.
2. Use `/rg pos`, then tap the first corner block and the opposite corner block to select the cuboid.
3. Create the region: `/rg define spawn` (choose a unique name for each area).
4. Apply the protections you need:

   - `/rg flag spawn build deny` — prevent block placement and breaking.
   - `/rg flag spawn pvp deny` — prevent player-versus-player combat.
   - `/rg flag spawn tnt deny` — prevent TNT explosions.
   - `/rg flag spawn use deny` — prevent interactions in the region.
   - `/rg flag spawn item-drop deny` — prevent item drops.

5. Add trusted builders/members explicitly: `/rg addmembers spawn PlayerName`.
6. Review with `/rg info spawn` and `/rg list`.

Use `/rg flag <region> <flag> allow|deny|none` to change a flag and `/rg removemembers <region> PlayerName` to revoke membership. Check the plugin's current `/rg list` output before using optional flags because available flags are plugin-version-specific.

## Important operational notes

- Regions are not pre-created because the default world is generated during first boot and a custom map/spawn was not supplied. Define the actual spawn after the world is ready.
- This plugin provides administrator-defined protected areas; it is not a player self-service land-claim/economy system.
- The Lobby's protection remains handled by NetworkSuite and should not be replaced with this Roleplay-only plugin.
- Back up `roleplay/plugin_data/WorldGuardPlugin/` and `roleplay/worlds/` together. Stop the Roleplay backend cleanly before taking a file-level backup.
