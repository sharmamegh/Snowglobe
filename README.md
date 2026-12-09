# Snowglobe

Animated desktop weather for macOS. Choose snowfall, cherry blossoms, monsoon rain, fireflies, autumn leaves, or meteors. Use the matching landscape or keep your own wallpaper. The Christmas scene includes an optional miniature village and moving train.

![Snowglobe's winter village and train](Christmas-preview.png)

## Run

Requires macOS 12 or later on Apple silicon or Intel. Unzip the gift archive, move Snowglobe.app to Applications, and open it. The downloadable build is ad hoc signed. See [the installation notes](START-HERE.txt) for first launch.

Choose a scene in the gallery. Click the snowflake in the menu bar to pause or resume effects, or reopen the gallery from the Dock. Command-Q quits the app. To share a scene and a personal note, choose **Make postcard**. A recipient can open the postcard in their own copy of Snowglobe.

## Build from source

Install Apple's Command Line Tools on a Mac, then run these commands from the repository root.

```sh
sh Source/build.sh
./Snowglobe.app/Contents/MacOS/Snowglobe --smoke-test
open Snowglobe.app
```

The build uses AppKit, Core Graphics and Core Animation. It builds both CPU architectures and generates the small gallery thumbnails locally. All six landscapes and the photographic-style miniature assets are bundled. The app runs offline.

## License

[MIT](LICENSE.txt). The bundled scene and icon artwork was generated for Snowglobe.
