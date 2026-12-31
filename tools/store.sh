#!/bin/zsh
# Makes the signed file for TestFlight and the App Store in build/store. It uploads nothing: that is done by hand
# in Transporter. Apple keeps the store certificate, and Xcode signs with it while exporting.
# `tools/store.sh simulator` makes the same version for a simulator, to try it first.
set -o pipefail
cd "${0:h}/.."
python3 generate_project.py >/dev/null || exit 1
out=build/store; mkdir -p $out
say() { grep -E "(error|warning):" $1 | grep -v "Metadata extraction" | sort -u | head -20 }
number=$(awk -F' = ' '/^CURRENT_PROJECT_VERSION/{print $2}' Store.xcconfig)
# Xcode has been seen to remember the number of the build before, whatever Store.xcconfig says. So it is given directly, and looked at in the end.
if [[ $1 == simulator ]]; then
  xcodebuild -project Project.xcodeproj -scheme App -destination 'generic/platform=iOS Simulator' -xcconfig Store.xcconfig CURRENT_PROJECT_VERSION=$number -configuration Release -derivedDataPath $out/simulator ARCHS=arm64 build > $out/simulator.log 2>&1; r=$?
  say $out/simulator.log; [[ $r == 0 ]] || { echo FAILED; exit $r }
  app=$out/simulator/Build/Products/Release-iphonesimulator/App.app; got=$(plutil -extract CFBundleVersion raw $app/Info.plist)
  [[ $got == $number ]] || { echo "FAILED: it says build $got, not $number"; exit 1 }
  echo $app; exit 0
fi
name=$(awk -F' = ' '/^MARKETING_VERSION/{v=$2} /^CURRENT_PROJECT_VERSION/{b=$2} END{print "pinza-" v "-" b}' Store.xcconfig)
[[ -e $out/$name.ipa ]] && { echo "$out/$name.ipa is already there. raise the build number, or move it away"; exit 1 }
work=$out/$name-$(date +%H%M%S); mkdir -p $work
xcodebuild -project Project.xcodeproj -scheme App -destination 'generic/platform=iOS' -xcconfig Store.xcconfig CURRENT_PROJECT_VERSION=$number -configuration Release -derivedDataPath $out/device -archivePath $work/pinza.xcarchive archive > $work/archive.log 2>&1 || { say $work/archive.log; echo "FAILED: $work/archive.log"; exit 1 }
say $work/archive.log
cat > $work/export.plist <<'P'
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>method</key><string>app-store-connect</string>
<key>destination</key><string>export</string>
<key>signingStyle</key><string>automatic</string>
<key>teamID</key><string>U2WQ5695SA</string>
<key>manageAppVersionAndBuildNumber</key><false/>
<key>uploadSymbols</key><true/>
</dict></plist>
P
xcodebuild -exportArchive -archivePath $work/pinza.xcarchive -exportOptionsPlist $work/export.plist -exportPath $work/signed -allowProvisioningUpdates > $work/export.log 2>&1 || { tail -15 $work/export.log; echo "FAILED: $work/export.log"; exit 1 }
got=$(unzip -p $work/signed/*.ipa 'Payload/*.app/Info.plist' | plutil -extract CFBundleVersion raw -)
[[ $got == $number ]] || { echo "FAILED: the file says build $got, not $number"; exit 1 }
mv $work/signed/*.ipa $out/$name.ipa && echo "$out/$name.ipa"
