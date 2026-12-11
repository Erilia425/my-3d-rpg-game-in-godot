# Enemies and Bosses

## Shared conventions

- Health pools use `HealthComponent` from `res://features/stats/health_component.gd`.
- Melee hits use the player's existing `AttackComponent` sweep and enemy collision group/layers. Weak-point colliders can opt into the same hit path.
- Boss health, phase, and encounter presentation use the existing `Events` signals and boss HUD. Persistent boss outcomes and one-time rewards are managed by `BossRewards` and `WorldState`.
- Many ordinary creatures use direct movement rather than `NavigationAgent3D`; inspect the specific script before assuming navigation behavior.

## Notable encounters

- Spider Mother: memory-sac weak point; the player can end the encounter in different ways.
- Myceliad Guardian: exposed core, phases, and a restoration option gated by a prior boss ability.
- Lantern Moth: the newly added blockout in Lantern Hollow. It detects the flashlight beam, follows its position, telegraphs a dive, and exposes its thorax after a miss. Rowan can spare it after weakening it. A headless smoke test covers the scene, exit, weak point, spare reward and gate; manual feel and lighting tuning is pending.
- Other threats include cave spiders, the Loose Shadow, the bone creature, the Underrooter, and quest enemies.

## Adding a creature

Prefer the existing health, attack, reward, save, and weak-point patterns. Give the player a readable cue before damage, ensure an encounter can be left or recovered from, and record which behavior is implemented, tested, or still a blockout. Preserve existing IDs and endings.
