```text
 ________                                              __
|        \                                            |  \
| $$$$$$$$\  ______    ______    ______   ______ ____   \$$ _______    ______
| $$__/ $$|      \  /      \  |      \ |      \    \ |  \|       \  |      \
| $$    $$ \$$$$$$\|  $$$$$$\  \$$$$$$\| $$$$$$\$$$$\| $$| $$$$$$$\  \$$$$$$\
| $$$$$$$ /      $$| $$  | $$ /      $$| $$ | $$ | $$| $$| $$  | $$ /      $$
| $$     |  $$$$$$$| $$__/ $$|  $$$$$$$| $$ | $$ | $$| $$| $$  | $$|  $$$$$$$
| $$      \$$    $$| $$    $$ \$$    $$| $$ | $$ | $$| $$| $$  | $$ \$$    $$
 \$$       \$$$$$$$| $$$$$$$   \$$$$$$$ \$$  \$$  \$$ \$$ \$$   \$$  \$$$$$$$
                   | $$
                   | $$
                    \$$
```

# Papamina

Mała aplikacja do paska menu macOS, która podtrzymuje pracę Maca podczas bezczynności.

## Instalacja

Pobierz plik DMG z sekcji **Releases** na GitHubie. Otwórz go i przeciągnij **Papaminę** do folderu **Aplikacje**. Aplikacja działa na macOS 13 lub nowszym, na Macach z Apple silicon i Intelem.

Aktualne wydania są podpisane lokalnie (ad hoc). Przy pierwszym uruchomieniu pobranej kopii macOS może wymagać potwierdzenia w **Ustawienia systemowe → Prywatność i ochrona → Otwórz mimo to**. [Instrukcja Apple](https://support.apple.com/pl-pl/102445)

## Użycie

- Kliknij ikonę, aby przełączyć **ON** (żółta) lub **OFF** (szara).
- Pod prawym przyciskiem wybierz **Włącz na** i ustaw 15 lub 30 minut, 1–4, 6 albo 8 godzin. Menu pokazuje godzinę zakończenia. Opcja **Bez limitu** anuluje odliczanie.
- **Zezwalaj na wygaszanie ekranu** pozwala wygasić ekran podczas podtrzymywania pracy Maca. Opcja jest domyślnie odznaczona, a aplikacja zapamiętuje wybór.
- Aplikacja uruchamia się po zalogowaniu w trybie **OFF**. Ręczne uśpienie lub zamknięcie klapy kończy aktywną sesję.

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
3. Utwórz opisany tag `vMAJOR.MINOR.PATCH`, odpowiadający wersji w `Info.plist`. Zmiany do opublikowanego wydania dostają kolejny tag.
4. Po podpięciu repozytorium na GitHubie wypchnij commit i tag. GitHub Actions zbuduje aplikację i utworzy **GitHub Release** z DMG. Opis wydania zostanie pobrany z opisu tagu. [GitHub CLI](https://cli.github.com/manual/gh_release_create)

Przy pierwszej publikacji utwórz puste repozytorium na GitHubie i podstaw jego adres w poleceniu:

```sh
git remote add origin https://github.com/TWOJ-LOGIN/NAZWA-REPO.git
git push -u origin main
git push origin --tags
```

Historia zmian obejmuje też wcześniejsze lokalne wersje opisane w changelogu. Tagowanie zaczyna się od `v1.3.1`, pierwszej wersji zapisanej w tym repozytorium.

## Licencja

Właściciel projektu może wybrać licencję na kod i ustalić warunki publikacji grafiki przed udostępnieniem repozytorium.
