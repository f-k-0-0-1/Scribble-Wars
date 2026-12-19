---
trigger: model_decision
description: "Apply whenever editing Scribble Wars weapons, combat feel, enemy AI, boss phases, hazards, perks, or multiplayer combat sync."
---
# Scribble Wars — Combat, AI & Balance Rules

1. **Use existing catalogs**: Register or balance weapons, heroes, perks, and upgrades through `weapon_catalog.gd`, `hero_catalog.gd`, `perk_catalog.gd`, and `upgrade_catalog.gd` rather than scattering stats across scene scripts.
2. **Respect enemy inheritance & squad AI**:
   - Keep shared enemy health, hit-flash, knockback, and death logic in `enemy_base.gd`.
   - Preserve `squad_tactics.gd` attack-token limits so enemies flank instead of dogpiling the player.
   - Keep Floor 3 boss phase logic isolated in `boss_warlord.gd`.
3. **Preserve combat feel hooks**: When adding new weapons, projectiles, or hazard kills (`explosive_barrel.gd`, `spike_trap.gd`), integrate with `combat_vfx.gd`, `floating_damage.gd`, and `AudioManager` rather than spawning ad-hoc effects.
4. **Check multiplayer impact**: If modifying player movement, weapon equips, or attacks in `player.tscn` / `equipment.gd`, verify whether `remote_player.gd` and `remote_equipment_visual.gd` need matching updates.
