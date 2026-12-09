# Contributing to Snowglobe

A useful contribution can be a five-minute test on a Mac we haven’t tried. Pick whichever route fits.

| What you can do | What to include |
| --- | --- |
| Test a release | Download the app from Releases. Tell us the app version, macOS version, chip, display setup, and whether first launch, pause, resume, and quit worked. |
| Report a bug | Give the shortest steps that reproduce it, the expected result, and what you actually saw. For visual issues, crop any screenshot to remove private desktop content. |
| Suggest a scene | Describe what appears, what moves, and how the user controls it. A sketch or a short recording is welcome. |
| Contribute art | Include a small preview, its origin, and permission to distribute it in this MIT-licensed project. Show how it reads at desktop scale. |

[Search existing issues or open one](https://github.com/sharmamegh/Snowglobe/issues). New contributors are welcome to ask for context before starting. Keep feedback specific and respectful.

## Make a code change

1. Fork the repository, clone your fork, and create a branch for one change.
2. Start in `Source/Snowglobe.m` for the desktop effects, `Source/Studio.inc` for gallery controls, or `Source/Gallery.inc` for scene previews.
3. Build and run the checks below on macOS. For a UI change, also try the normal interaction in the app. For example, pause and resume after changing a scene.
4. Open a pull request against `main`. Explain what changed for users, how you tested it, and any configurations you could not test. Link the related issue if one exists.

```sh
sh Source/build.sh
./Snowglobe.app/Contents/MacOS/Snowglobe --smoke-test
codesign --verify --strict Snowglobe.app
```

Keep generated app bundles out of pull requests. For a performance change, include the scene, display setup, and before/after measurement so another contributor can repeat it.
