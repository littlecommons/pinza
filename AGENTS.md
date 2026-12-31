# pinza, the closet app

By little commons: small, free, open source (MIT), no ads, accounts, tracking or network. The name is "pinza"; on the App Store it is "pinza — closet and outfits", because "pinza" alone was taken.
Write about it in plain, short words, without jargon.

## where things are

- `Brand.xcconfig`: name, ID, contact and web address. Nothing else says them. Renaming = this file + `tools/icons.sh <name>` + README.
- `Store.xcconfig`: the ID (`com.may.pinza`), version and build number of the store version. Raise the build number for every file that is uploaded.
- `Kit/`: a Swift package without any interface, tested on the Mac.
  - `Model`: pieces, outfits, days, washes, trips, setup. What is ready, due or in the wash is **always worked out from days and washes, never saved**.
  - `Drawings`: every piece of clothing as shapes, in real centimeters. `FlatLay` lays an outfit out. Pieces with a `design` are drawn by `Tailor` (`Uppers`, `Lowers`, `Shoes`, `Smalls`); without one, by the first drawings in `Garments`, which must never change. `Hands` finds the part under a finger, bends the drawing, and works out which choices make a difference.
  - `Forms.swift` has everything there is to start from, `Design.swift` what can be chosen. `pieces.txt` is a hundred real pieces as recipes: the wish list and its test.
  - `Storage`: SQLite, one JSON document for each item. A change is saved whole or not at all, and gives back its undo.
  - `Exchange`: the shared file (zip: `closet.json`, `clothes.csv`, `pictures/`), photos (background, color, kind). `SeeThrough` finds pictures that already have no background.
  - `Rows`: the rows of buttons. In the package so that a test can lay them out in the real layout system.
  - `drawsheet`: pictures of the drawings, without a simulator. `list` draws `pieces.txt`, `before` shows each kind from 1.0 (2) beside what it becomes when its drawing is changed (they must look like the same piece), `speed` times a full closet, `near` lists the choices that look most alike, `try out.png 5 260 "tshirt fit:boxy" ...` draws recipes at one scale (`"sneakers ^vamp:-7,4.7"` pulls a point by hand).
- `App/`: the screens. `Shared/Library.swift` is the only way to the data. `Shared/Rehearsals.swift` and `Shared/Demo.swift` are for tests and pictures and are only in debug builds.
- `docs/state.md`: every wish with its true state, and ideas for later.

## commands

- `tools/build.sh [release]`: makes the project and builds for the simulator, 1 to 2 minutes.
- `tools/store.sh`: makes the signed file for TestFlight in `build/store`, and stops when the build number inside isn't the one in `Store.xcconfig`. It uploads nothing. `tools/store.sh simulator` makes the same version for a simulator.
- `tools/test.sh`: all tests at once, on the Mac.
- `tools/shoot.sh <simulator> <folder> "name|arguments" ...`: pictures of any page. Arguments are listed in `Rehearsals.swift`. One at a time per folder: they share a marker file. `-room 375x637` gives the adding pages the space of the smallest iPhone. `-demo` fills the "shots" closet, never the real one.
- `tools/sheet.sh`: puts pictures side by side. `tools/icons.sh [name]`: draws the icons and sets one. `swift tools/names.swift docs/names.png`: the picture with the names.
- On the Mac where little commons is made, simulators only through `../tools/sim` (take, keep, free, done), since several apps share them.

## rules

- Never lose or silently change data. A new format needs a new version and must still read the old ones. A file from a newer version is refused, not half read.
- Every change goes through `Library.change`, so it can be undone.
- Only the kind of a piece is required. No question may stand between a person and hanging something up.
- A new person sees an empty closet. Made-up clothes only in the "shots" closet.
- The little commons language: paper, ink, soft text and lines have the same values in every app. Hazel `#d4be9a` / `#3a2e22` is this app's own field, walnut `#5b3a24` / `#e0c296` its accent. Colors only from `Theme.swift`.
- today, closet and wash are filled with the field; pages to read (diary, a piece, settings) are paper. The clothes lie and hang right on it: no cards, no shadows, no gradients, few words, all lowercase.
- Drawings have one line width (`Pen.width`). Text on any color needs a contrast of 4.5 or more. On the field use `fieldQuiet` and `fieldLine`, not `quiet` and `hair`.
- After changing a main screen, look at it beside so la and ladera, as in `docs/pictures/family.png`.
- Whatever can be chosen must change the drawing. `Garments.options` and `extras` leave out the rest by comparing drawings, and tests check it.
- Nothing moves away under a finger: the shelves of a day keep their order while the day is open.
- Photos are made smaller and lose their location before they are kept.
- Look at large text, dark, iPad and the foldable before calling a page done.
- Don't push, publish or register anything without the owner's word.

## decisions

- The store version is `com.may.pinza`, the test version `com.may.closet.dev`. They sit side by side with their own closets. A closet moves between them with "share a copy" and "bring a copy in".
- Background removal and recognizing clothes don't run in the simulator. There the whole photo is kept and the app asks for the kind. The same code is tested on the Mac. The camera page opens there, but takes no picture.
- A picture that already has no background is kept as it is and never cut out again: one picture is both the original and the cut-out (the same id), and "whole photo" isn't offered. Only the empty space around it goes. An alpha channel with nothing see-through in it counts as an ordinary photo.
- Pictures for a page are unpacked one after the other with `Pictures.read`. Never unpack many in tasks of their own: HEIC blocks its thread, all of Swift's threads wait for each other, and the page stays empty for good.
- `Piece.design` is an addition, not a new format: 1.0 (2) skips it and reads `type`, `cut`, `pattern` and `colors`, which `Piece.draw` keeps in step. An old piece gets a design only when somebody changes its drawing.
- No brand logos among the shapes.
- Care signs are drawn by us, with words: the official symbols are a trademark.
- "how many of these" multiplies the wears before a wash (five equal t-shirts).
- "left the closet" keeps the history. "delete" forgets it, and says so.
- Undo goes from the newest change backwards, up to 30, while the app is open.
- The bounds in the drawing test (width under 92) include the outline.
