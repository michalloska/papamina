# Współtworzenie Papaminy

## Pull requesty

Zrób fork repozytorium, utwórz gałąź ze zmianą i otwórz pull request do `main`. Do scalenia potrzebna jest akceptacja właściciela kodu `@michalloska`. Po zmianie kodu w zaakceptowanym PR-ze GitHub poprosi o ponowną akceptację.

## Budowanie lokalnie

Potrzebujesz macOS z Xcode lub Command Line Tools zawierającymi Swift 6.

```sh
./build.sh
./package.sh
```

W folderze `build/` znajdziesz uniwersalny pakiet `.app` i instalator DMG.

## Wydania

1. Zaktualizuj `CFBundleShortVersionString` i zwiększ `CFBundleVersion` w `Info.plist`.
2. Dopisz zmiany na początku [CHANGELOG.md](CHANGELOG.md), zbuduj aplikację i DMG, a następnie zapisz wydanie w osobnym commicie.
3. Po scaleniu PR-a utwórz na commicie wydania w `main` opisany tag `vMAJOR.MINOR.PATCH`, odpowiadający wersji w `Info.plist`. Zmiany do opublikowanego wydania dostają kolejny tag.
4. Wypchnij tag. GitHub Actions zbuduje aplikację i utworzy **GitHub Release** z DMG. Treść opisu wydania pochodzi z adnotacji tagu. [GitHub CLI](https://cli.github.com/manual/gh_release_create)

Przy pierwszej publikacji utwórz puste repozytorium na GitHubie i podstaw jego adres w poleceniu:

```sh
git remote add origin https://github.com/TWOJ-LOGIN/NAZWA-REPO.git
git push -u origin main
git push origin --tags
```

Tagowanie zaczyna się od `v1.3.1`, pierwszej wersji zapisanej w tym repozytorium. Changelog obejmuje również wcześniejsze lokalne wydania.
