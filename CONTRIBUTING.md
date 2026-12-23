# Contributing

## What belongs here

- A program that is mature, that its project publishes, and that can be used with a controller alone, from its first start to its end.
- Official builds first. A build of our own only when the official one cannot work on Hearth, with its patches and its sources beside it.
- Nothing that comes from a commercial game: no file, no picture, no address where one could be found, no program that holds its translated code.

## Write a recipe

The format is described in Hearth's [ADR 0041](https://github.com/Cheeenxiii/hearth/blob/main/docs/adr/0041-recipes.md). A recipe is a directory of `recipes/`, named by its `id`:

```
recipes/example-quest/
  recipe.toml
  program/     files laid over the program, such as a preparation script
  home/        files laid over its home directory, such as its first settings
```

- Every download names one version. An address whose file changes is refused.
- The game must open full screen, without a launcher, a question about the network or a name to type.
- A line of the recipe whose reason cannot be guessed has a comment that gives it.
- Raise `revision` with each change to a published recipe.

## Check it

```sh
tools/recipes.py check            # the format, without the network
tools/recipes.py verify <id>      # downloads everything; needs bsdtar and unsquashfs
tools/recipes.py pack dist        # writes the .hearth-recipe archives
python3 -m unittest discover tools
reuse lint
```

Then start the program from what the recipe lays out, use it with a controller, and write in [docs/trials.md](docs/trials.md) what you saw and what you did not try.

## Propose it

One change per pull request, on a branch of its own, in English. Commit messages and pull requests carry no link to an agent's session; CI refuses them. By contributing, you agree that your work is published under the [GPL-3.0-or-later](LICENSE).
