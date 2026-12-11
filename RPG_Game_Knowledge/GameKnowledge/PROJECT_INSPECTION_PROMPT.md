# Project Inspection and Handoff Checklist

This file is a reusable checklist for future work on the existing Godot project, not a claim that every feature has been tested.

Before changing anything:

1. Read root `AGENTS.md`, `README.md`, and the relevant files in `GameKnowledge/`.
2. Inspect current Git changes so existing work is preserved.
3. Check the real scene, script, resource, item IDs, save path, signals, and input action involved.
4. Separate implemented behavior, partial content, proposed ideas, and unverified code.
5. Keep the change small, integrate with existing project systems, and list every changed file.
6. Do not claim runtime or test success without running the relevant project checks or playing it in Godot.
7. For imported or generated art, record source, license, credit, modifications, and project path in the asset register.

The project is a Godot 4.7.2 single-player 3D RPG. Rowan is the player; Fern is an NPC. The detailed current state belongs in `README.md` and current project code, not in old assumptions about a starter room or one enemy.
