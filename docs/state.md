# state, 31 december 2026

The store version is made for the owner's own TestFlight, without extensions or special features. The code is public at github.com/littlecommons/pinza.
- 1.0 (1): the first file. **On a page with many cut-out photos they can stay empty**, sometimes after a restart too; nothing is lost.
- 1.0 (2): that is repaired. Pictures without a background, such as a png, can be hung up, and pictures can come from files.
- 1.0 (3): the clothing editor. Nearly any piece can be drawn, so that no picture is needed.
- 1.0 (4): the cuts within one kind. Necks, collars, fits, lengths, shoulders, sleeves and hems that people really tell apart, visible on the rail too.
- 1.0 (5): "low stand" is called mock neck, there is a mock-neck t-shirt to start from, and names with a hyphen are found as two words too.
- 1.0 (6): buttons no longer fall onto the row below (the heel under the arrows, seen by the owner on their iPhone). When a shoe is pulled by hand its sole stays flat and the toes stay on it.
- next: "source code" in settings, beside "write to us". It isn't in 1.0 (6).

"tried" means used or looked at in the simulator. The owner uses it on their iPhone since 1.0 (5); what is written here was tried in the simulator.

## adding clothes
| wish | state |
|---|---|
| from the app's own drawings: about 180 things to start from, or one that's in the closet | done, tried |
| touch a part to change its shape, color, fabric or pattern | done, tried |
| words, numbers, shapes and lines drawn with a finger; moved, sized and turned | done, tried |
| shape by hand, both sides or one | done, tried for every kind, also narrow and with large text. A shoe that was pulled in 1.0 (3) to (5) looks a little different, because its sole is flat now |
| a color from a photo | done, tried with a made-up photo |
| cuts within one kind: fit and length apart, so boxy and cropped go together; necks, bands, shoulders, sleeves, hems, legs | done, tested: they differ by a set amount at the size of a tile |
| the 116 real pieces of `Kit/pieces.txt` (103, and 13 that differ by their cut alone) | done, tested: all can be made with what the editor offers, and no two look the same. Which don't look good yet is below |
| three pieces made by tapping alone | tried: a boxy cropped t-shirt, a raglan one with navy sleeves, bootcut trousers in rust |
| clothes from 1.0 (2) stay as they were | done, tested: same shapes, same file. Updated to 1.0 (4) in the simulator with 50 pieces, an outfit and 8 pictures: every stored byte and the closet page are the same; 1.0 (2) also opens closets from 1.0 (3), without the new details |
| several photos at once from the photo picker | done, tried with the real picker |
| pictures that already have no background (png and others) | done, tried with made-up pictures: they stay see-through, empty space around them goes, also in a copy. webp not tried |
| pictures from files, several at once | done, tried with the real file page |
| camera | built. the page opens and closes in the simulator; **taking a picture is not tried** |
| background removed on the device | built, tested on the mac with made-up photos, **not tried on a phone nor with real clothes** |
| kind and color suggested from the photo | same. it knows the simple kinds and asks when it isn't sure |
| only the kind is required; look can be changed later | done, tried |

### pieces that can be made but don't look good yet
- flip-flops: they look like slides, the strap between the toes is missing
- strappy high-heeled sandals: hard to read, most of all when small
- kimono: the sleeves are too short and too narrow
- flannel shirt and wrap blouse: buttons, pockets and the tie get lost in a busy pattern
- suede fringe jacket: the fringe is faint when it has the color of the jacket
- knit and ribs are left out when a drawing is very small, on purpose

### decided while building 1.0 (4), for the owner to look at
- Fit and length are two choices. Boxy is wide at a normal length; oversized is larger all over, longer too.
- Loose, oversized, tapered, flared, pencil, high, low and side slits are drawn more strongly. A piece made in 1.0 (3) with one of these looks a little different now. Pieces from 1.0 (2) don't.
- The editor opens on shape instead of color.
- The drawing gets smaller while somebody scrolls through the choices, and comes back at the top.
- Tops and jackets to start from are drawn at one scale, so that oversized looks oversized.

## details
| wish | state |
|---|---|
| name, brand, size, material, colors, season, place, price, day bought, care, notes | done, tried |
| lent to whom | done, tried |

## wearing
| wish | state |
|---|---|
| today and past days in a few taps, saved outfits, same as yesterday | done, tried over several days |
| calendar | done, tried |
| last worn, how often, cost per wear | done, tested |

## washing
| wish | state |
|---|---|
| wears before a wash, by kind, changeable, or never | done, tested |
| ready, due, basket, in the wash | done, tried |
| loads by color and care, several at once | done, tested and tried |
| history of washes | done, tried |
| undo for everything | done, tried. up to 30 steps while the app is open |

## finding and looking back
| wish | state |
|---|---|
| search and filters, not worn for long, numbers | done, tried |
| packing list | done, tried |
| given away or sold, history kept | done, tried |

## data
| wish | state |
|---|---|
| on the device only, offline, no network | done |
| export and import with photos | done, tried: a closet of 35 pieces went out and came back into an empty one |
| photos resized, location removed | done, tested |
| format version from day one | done, tested |

## look
| wish | state |
|---|---|
| own color (hazel), lowercase, light and dark | done, tried |
| the little commons language, beside so la and ladera | done, see `pictures/family.png` |
| shared intro, "by little commons", "also by" with seven apps | done, tried |
| iphone, ipad both ways, foldable closed, open and half open | done, tried |
| large text | done, looked at on the main pages |
| voiceover | everything has a name and a value; **not listened to** |
| reduced motion | built in, not tried |
| all texts lowercase | done, except the system's own date picker |

## name and icon
The name stays pinza, with the clothespin: decided by the owner on 30 december 2026. The other names and icons are in `names.png`.

## still to decide
Whether the app links to its page, https://littlecommons.org/pinza/, which is public since 30 december 2026. The contact addresses are decided: hello and privacy, shared by all apps, with "pinza" as the subject.

## ideas for later
icloud sync · widgets · apple watch · suggestions of what to wear · an evening reminder · shortcuts and siri · planning days ahead · spanish · the weather (needs a server, so probably never)
