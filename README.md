# Hearth recipes

Community recipes that let [Hearth](https://github.com/Cheeenxiii/hearth), a game console operating system, install games and apps made by other communities: engines rebuilt for old games, free games, and apps for the living room.

A recipe is a short text file. It says where a project publishes its program, how to start it with a controller alone, and which files the player must bring from their own copy of a game. It holds no program and no game.

> [!IMPORTANT]
> Hearth cannot install recipes yet. These are drafts, laid out and started by hand in a sandbox close to Hearth's. [What was tried](docs/trials.md) says how far each one went.

| Recipe | Program | What the player brings |
|---|---|---|
| [Diablo](recipes/diablo/recipe.toml) | [DevilutionX](https://github.com/diasurgical/devilutionX) | The game, or its free demo |
| [Doom](recipes/doom/recipe.toml), [Doom II](recipes/doom-2/recipe.toml) | [UZDoom](https://github.com/UZDoom/UZDoom) | The game |
| [Freedoom: Phase 1](recipes/freedoom-1/recipe.toml), [Phase 2](recipes/freedoom-2/recipe.toml) | [UZDoom](https://github.com/UZDoom/UZDoom) | Nothing |
| [SuperTuxKart](recipes/supertuxkart/recipe.toml) | [SuperTuxKart](https://supertuxkart.net) | Nothing |
| [The Elder Scrolls III: Morrowind](recipes/morrowind/recipe.toml) | [OpenMW](https://openmw.org) | The game |

This repository is a separate project: Hearth neither ships nor suggests these recipes. It is not affiliated with the projects above, nor with the owners of the games. Trademarks belong to their owners.

To add or change a recipe, see [CONTRIBUTING.md](CONTRIBUTING.md). The recipes and the tools are published under the [GPL-3.0-or-later](LICENSE); each recipe names the licence of its program.
