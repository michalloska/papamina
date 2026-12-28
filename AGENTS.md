# Wydawanie aplikacji

Każde nowe wydanie aplikacji dostaje własny commit, wpis w `CHANGELOG.md` i opisany tag `vMAJOR.MINOR.PATCH` zgodny z wersją w `Info.plist`. Przed tagowaniem uruchom `./build.sh` oraz `./package.sh`. Commituj kod i zasoby wejściowe. Pakiety aplikacji oraz DMG dodawaj jako artefakty wydania.

Po wypchnięciu tagu do repozytorium na GitHubie workflow publikuje odpowiadający mu GitHub Release. Wysyłaj zmiany do zdalnego repozytorium za zgodą użytkownika.

Instrukcje budowania i publikowania są w [CONTRIBUTING.md](CONTRIBUTING.md).

Zmiany do `main` przechodzą przez pull request z akceptacją właściciela kodu `@michalloska`.
