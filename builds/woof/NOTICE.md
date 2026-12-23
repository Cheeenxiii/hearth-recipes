Woof! 16.0.0 by [Fabian Greffrath and others](https://github.com/fabiangreffrath/woof), for playing Doom with the player's own copy, and Freedoom. It holds no file of a commercial game.

It is built from the sources that Debian publishes, which are those of the project without its examples, its SoundFont, its Windows programs and a library.

Changed from the original on 2026-12-23:

- the texts of Chex Quest and Chex Quest 2 are left out, of the sources too;
- the files of its tests are left out of the sources;
- GeneralUser GS 2.0.3 plays the music.

Licences, whose texts are in `licences/`:

- the program is under the GPL-2.0-or-later. With some of its files, and with the libraries it is built with, the whole is under the GPL-3.0-or-later. `licences/woof/README.md`, under "Legalese", and `licences/woof/copyright`, by Debian, give the authors and the licences of its parts, pictures and sounds included. Neither names `M_strcasestr`, in `src/m_misc.c`, by [chux](https://stackoverflow.com/questions/27303062), under the CC-BY-SA-3.0;
- `soundfonts/GeneralUser-GS.sf2` is by S. Christian Collins, and has a licence of its own. It allows its use in programs, and says that the origin of some of the samples is not known for certain;
- `lib/libopenal.so.1` holds the KEMAR measurements of Bill Gardner and Keith Martin, copyright 1994 MIT Media Laboratory, provided free with no restrictions on use as long as the authors are cited.
