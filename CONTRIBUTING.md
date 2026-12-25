# Contributing

## What belongs here

A program that is mature, that its project publishes, and that can be used with a controller alone, from its first start to its end. Official builds come first. A build of our own is for a program whose official one cannot work on Hearth.

**Accepted**: code written independently of the original game, or released by those who hold its rights.

**Refused**, without exception:

- a program that needs or carries a key, a firmware or an encrypted console program, or that circumvents a protection in any other way;
- a recipe or a download that holds data of a commercial game, edited or not, or its code translated by a machine. The data of a game that its rights holders offer free to everyone and for good, by a public statement, may be downloaded from where they allow it and within their terms, unmodified unless those terms allow sharing changes;
- a recipe that names the files of a console game;
- an address where the files of a commercial game could be found.

**Lists of facts, for a program that reads saves.** Such a program may carry the lists it needs to understand them: the names of creatures, moves, items and places, their values, and where each is found, even where a list keeps the layout it has in the game. This holds for no other kind of program, and for nothing else made or written for the game: pictures, sounds, maps, dialogue, descriptions and sentences, code, and any file that a game or its maker gave out, such as the gift of an event. A program built on a library that holds some of these leaves them out of its build and of the sources published with it.

**Exceptions** are for code reconstructed by hand from the original's, which is neither written independently nor released. Each is named here with its reason:

- `diablo`: DevilutionX continues Devilution, whose authors rebuilt the source of the game by hand, with the help of debugging information its publishers had left in two releases. It asks the player for the game's own files, and its licence allows sharing it only free of charge and for no commercial purpose. Its build also holds pictures that the project's artists drew to continue the game's screens on a wide display; none of the game's own is among them. The rights holder has given no permission that we know of: the recipe goes at their first request.

## Contested recipes

Whoever holds rights to something a recipe points to can [open an issue](https://github.com/hearth-console/hearth-recipes/issues/new?template=contest.md). The recipe is taken out first and discussed after. The owner of this repository answers for what it lists.

## Write a recipe

The format is described [by Hearth](https://github.com/hearth-console/hearth/blob/main/protocols/recipe.md), whose own tool checks it. A recipe is a directory of `recipes/`, named by its `id`:

```
recipes/example-quest/
  recipe.toml
  program/     files laid over the program, such as a preparation script
  home/        files laid over its home directory, such as its first settings
```

- Every download names one version. An address whose file changes is refused.
- The game must open full screen, without a launcher, a question about the network or a name to type.
- A download that the project does not publish says who does, with its licence and its sources.
- The `builder` of our own builds is `Community recipes`. Hearth keeps its name, and the ids that start with `hearth-`, for its own apps.
- A line of the recipe whose reason cannot be guessed has a comment that gives it.
- Raise `revision` with each change to a published recipe.

## Build a program

A build of our own is a directory of `builds/`: `build.sh`, `NOTICE.md` and `patches/`. A change is offered to the project first.

```sh
builds/run.sh <program>           # needs docker; writes dist/<program>.tar.zst and its sources
```

- `NOTICE.md` names the version, and says what differs from the original and which licences apply.
- Every source is pinned by its SHA-256, and the tools by a date of the Arch Linux Archive, the one of Hearth's image. Two builds of the same commit give the same bytes.
- What a program needs and Hearth's image lacks is built with it. What has no clear licence, or comes from a game, is left out of the program and of the sources published with it.
- `version` holds the version of the program and the number of the build, as in `1.1.18-1`. Once the change is merged, a new `version` publishes the release `<program>-<version>`, with the program and the exact sources of all it holds. A change without one publishes nothing. If a build fails there, raise its number in the change that repairs it. The recipe comes after, in a pull request of its own.

## Check it

```sh
tools/hearth-recipe check recipes/<id>               # the recipe, as the console reads it; needs Rust
tools/hearth-recipe pack --output dist recipes/<id>  # writes the .hearth-recipe archive
tools/downloads.py <id>                              # downloads everything; needs bsdtar and unsquashfs
python3 -m unittest discover tools
reuse lint
```

Then start the program from what the recipe lays out, use it with a controller, and write in [docs/trials.md](docs/trials.md) what you saw and what you did not try.

## Propose it

One change per pull request, on a branch of its own, in English. Commit messages and pull requests carry no link to an agent's session; CI refuses them. By contributing, you agree that your work is published under the [GPL-3.0-or-later](LICENSE).
