# pinza

a closet app for iphone and ipad. hang up your clothes from photos or drawings, touch what you wear, and see what's clean, what needs a wash and what you never put on. by [little commons](https://littlecommons.org): free, open source, without ads, accounts or tracking. everything stays on the device.

![the main screens](docs/pictures/phone.png)

## building it

Needs a Mac with Xcode 27 and an iPhone or iPad with iOS 26 or later. No other packages.

```
python3 generate_project.py     # makes Project.xcodeproj from the files
tools/build.sh                  # builds for the simulator
tools/test.sh                   # the tests, on the Mac
```

For your own phone, put your team in `generate_project.py` and your own ID in `Brand.xcconfig`, then open `Project.xcodeproj` and run it. Removing the background of a photo doesn't work in the simulator, only on a device.

The name, ID, contact and web address are in [Brand.xcconfig](Brand.xcconfig). How it is put together is in [AGENTS.md](AGENTS.md), and what is done and what isn't in [docs/state.md](docs/state.md).

## license

[MIT](LICENSE)
