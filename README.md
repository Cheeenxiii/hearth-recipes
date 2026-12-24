# Hearth recipes

Community recipes that let [Hearth](https://github.com/hearth-console/hearth), a game console operating system, install games and apps made by other communities: engines rebuilt for old games, free games, and apps for the living room.

A recipe is a short text file. It says where a project publishes its program, how to start it with a controller alone, and which files the player must bring from their own copy of a game. It holds no game. The few programs whose official build cannot work on Hearth are [built here](CONTRIBUTING.md#build-a-program), and published with their sources.

> [!IMPORTANT]
> Hearth cannot install recipes yet. These are drafts, laid out and started by hand in a sandbox close to Hearth's. [What was tried](docs/trials.md) says how far each one went.

| Recipe | Program | What the player brings |
|---|---|---|
| [Beneath a Steel Sky](recipes/beneath-a-steel-sky/recipe.toml) | [ScummVM](https://www.scummvm.org) | Nothing |
| [Diablo](recipes/diablo/recipe.toml) | [DevilutionX](https://github.com/diasurgical/devilutionX) | The game, or its free demo ([why it is an exception](CONTRIBUTING.md#what-belongs-here)) |
| [Doom](recipes/doom/recipe.toml) | [Woof!](https://github.com/fabiangreffrath/woof) | The game |
| [Doom II](recipes/doom-2/recipe.toml) | [Woof!](https://github.com/fabiangreffrath/woof) | The game |
| [Flight of the Amazon Queen](recipes/flight-of-the-amazon-queen/recipe.toml) | [ScummVM](https://www.scummvm.org) | Nothing |
| [Freedoom: Phase 1](recipes/freedoom-1/recipe.toml) | [Woof!](https://github.com/fabiangreffrath/woof) | Nothing |
| [Freedoom: Phase 2](recipes/freedoom-2/recipe.toml) | [Woof!](https://github.com/fabiangreffrath/woof) | Nothing |
| [Heroes of Might and Magic II](recipes/heroes-2/recipe.toml) | [fheroes2](https://github.com/ihhub/fheroes2) | The game |
| [Moonlight](recipes/moonlight/recipe.toml) | [Moonlight](https://moonlight-stream.org) | A computer that runs Sunshine |
| [SuperTuxKart](recipes/supertuxkart/recipe.toml) | [SuperTuxKart](https://supertuxkart.net) | Nothing |
| [The Elder Scrolls III: Morrowind](recipes/morrowind/recipe.toml) | [OpenMW](https://openmw.org) | The game |

Hearth neither ships nor suggests these recipes; the owner of this repository answers for them. [What belongs here](CONTRIBUTING.md#what-belongs-here) says what is accepted and refused, and [how to contest a recipe](CONTRIBUTING.md#contested-recipes). Trademarks belong to their owners, who have no part in this repository.

To add or change a recipe, see [CONTRIBUTING.md](CONTRIBUTING.md). The recipes and the tools are published under the [GPL-3.0-or-later](LICENSE); each recipe names the licence of its program.
