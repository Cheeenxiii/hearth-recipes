Moonlight 6.2.0 by the [Moonlight team](https://github.com/moonlight-stream/moonlight-qt), for playing on the television the games of a computer that runs Sunshine. It is built for Wayland, which the project's own build for Linux leaves out.

Changed from the original on 2026-12-23: DejaVu Sans Mono draws the statistics, in place of ModeSeven, whose terms are unclear. ModeSeven is left out of the sources too.

It does not play in HDR, which needs a renderer that is not built in.

Licences, whose texts are in `licences/`:

- the program is under the GPL-3.0. It holds parts under the LGPL-2.1 (h264bitstream), MIT (ENet, nanors, QMdnsEngine) and Zlib (SDL_GameControllerDB) licences, icons by Google under the Apache-2.0, and `AutoResizingComboBox.qml`, from [Stack Overflow](https://stackoverflow.com/questions/45029968), under the CC-BY-SA-3.0;
- DejaVu Sans Mono, inside the program, is under the terms of Bitstream Vera and Arev;
- Qt 6.12.1 is under the LGPL-3.0, and FFmpeg 9.1 under the LGPL-2.1-or-later, with dav1d in it, under the BSD-2-Clause. They are in `lib/`, `plugins/` and `qml/`, and can be replaced by changed versions. `licences/qt*/` names the parts that Qt took from others;
- the other libraries, OpenSSL, SDL, SDL_ttf, Opus and zlib, have licences of their own, all compatible with the GPL-3.0.
