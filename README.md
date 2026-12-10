<div align="center">

# Snowglobe

**A miniature world on your Mac desktop.**

Snow settles on a window. Move it and the flakes scatter.

**[Download for Mac](https://github.com/sharmamegh/Snowglobe/releases/latest/download/Snowglobe-Gift.zip)** · [Release notes](https://github.com/sharmamegh/Snowglobe/releases/latest) · [Contribute](CONTRIBUTING.md)

macOS 12 or later · Apple silicon and Intel · Free and open source

</div>

![Christmas Village at dusk, with a steam train passing the snow-covered station](Christmas-preview.png)

## Choose your scene

| Christmas village | Cherry blossom | Monsoon |
| :---: | :---: | :---: |
| ![Snowy alpine valley](Source/Artwork/scene-0.jpg) | ![Flowering cherry trees beside a river](Source/Artwork/scene-1.jpg) | ![Rain over forested hills](Source/Artwork/scene-2.jpg) |
| **Firefly meadow** | **Autumn leaves** | **Meteor shower** |
| ![Fireflies over a twilight meadow](Source/Artwork/scene-3.jpg) | ![Russet leaves beside a still lake](Source/Artwork/scene-4.jpg) | ![Stars above an alpine lake](Source/Artwork/scene-5.jpg) |

### Get started

1. **Install.** Unzip the download, drag **Snowglobe.app** into **Applications**, then open it.
2. **Pick a scene.** Adjust **Weather intensity**. Switch off **Scene wallpaper** to keep your own desktop background.
3. **Play or pause.** Use the **❄ snowflake menu** or the **Desktop** menu. The Dock icon reopens the gallery. **⌘Q** quits.

**First launch:** Version 1.3.1 is ad hoc signed and has no Apple notarization ticket. macOS may ask for approval. [First-launch help](START-HERE.txt)

**Send a scene to someone.** Choose **Make postcard**, write a note, and send the saved postcard to a friend with Snowglobe. A Christmas postcard comes with the download.

### In the 1.4 development build

Open the snowflake menu to choose wind direction, enable deeper snowbanks, keep windows clear, select displays, or shuffle scenes every three hours. Switch off **Shake snow loose** to keep drifts attached during movement. Use **Keep weather off** to keep any app clear. **Ignore see-through windows** stops snow from piling up above floating cards and toolbars; it asks for Screen Recording access, looks only at the top edge of each window, and saves nothing. Postcards open in a preview; **Use this scene** applies the sender’s scene, wind and intensity.

## Help shape the next scene

| If you enjoy… | A good place to start |
| :--- | :--- |
| Trying Mac apps | Try a first launch on an Intel Mac or a second display. Tell us your macOS version and what happened. |
| Illustration or motion | Sketch one scene and one interaction. What moves when someone drags a window or moves the pointer? |
| Building native apps | Explore the [desktop effects](Source/Snowglobe.m), [gallery controls](Source/Studio.inc), or [scene previews](Source/Gallery.inc). |

[Product roadmap](ROADMAP.md) · [Read the contributor guide](CONTRIBUTING.md) · [Report a bug or suggest a scene](https://github.com/sharmamegh/Snowglobe/issues)

<details>
<summary><strong>Build and test on your Mac</strong></summary>

Install Apple’s Command Line Tools, then run:

```sh
git clone https://github.com/sharmamegh/Snowglobe.git
cd Snowglobe
sh Source/build.sh
./Snowglobe.app/Contents/MacOS/Snowglobe --smoke-test
open Snowglobe.app
```

Snowglobe uses AppKit, Core Graphics, and Core Animation. The build produces a universal app and generates Retina gallery thumbnails. All six scenes run offline with bundled artwork.

</details>

### License

[MIT](LICENSE.txt). The bundled scene and icon artwork was generated for Snowglobe.
