# Release AI off day / 发布指南

Build from the reviewed commit on a Mac. Use a fresh output directory and keep all signing credentials in Keychain. A local build is ad hoc signed. Only the final stapled ZIP is a distribution artifact.

在 Mac 上从核对过的提交构建，使用全新输出目录。签名凭据仅存放在钥匙串中。本地构建使用临时签名，正式分发使用装订公证票据后重新打包的 ZIP。

```sh
./Scripts/test.sh
UNIVERSAL=1 OUTPUT_DIR=dist/candidate ./Scripts/build.sh
app="dist/candidate/AI off day.app"
./Scripts/check-universal.sh "$app/Contents/MacOS/AI off day"
codesign --force --options runtime --timestamp --sign "${APPLE_SIGNING_IDENTITY:?}" "$app"
codesign --verify --strict --deep --all-architectures "$app"
ditto -c -k --keepParent --norsrc "$app" dist/submission.zip
```

After approval to submit to Apple, check the notarization result. Continue only after Accepted. Validate the ticket and Gatekeeper assessment before packaging. Repeat validation on a fresh extraction. The release tag, version and checksum must refer to those exact final bytes.

获得提交 Apple 的许可后，检查公证结果。仅在 Accepted 后继续。验证公证票据与 Gatekeeper，再打包并解压复验。版本、标签和校验值须对应最终文件。

```sh
xcrun notarytool submit dist/submission.zip --keychain-profile "${APPLE_NOTARY_PROFILE:?}" --wait
```

```sh
xcrun stapler staple "$app"
xcrun stapler validate "$app"
spctl --assess --type execute --verbose=2 "$app"
version=$(plutil -extract CFBundleShortVersionString raw "$app/Contents/Info.plist")
zip="AI-off-day-$version-macOS-universal.zip"
ditto -c -k --keepParent --norsrc "$app" "dist/$zip"
(cd dist && shasum -a 256 "$zip" > SHA256SUMS)
ditto -x -k "dist/$zip" dist/verified
codesign --verify --deep --strict --all-architectures "dist/verified/AI off day.app"
xcrun stapler validate "dist/verified/AI off day.app"
spctl --assess --type execute --verbose=2 "dist/verified/AI off day.app"
```

The editable icon is in `Resources/AppIcon.icon`. Run `./Scripts/icons.sh` with Xcode's Icon Composer to refresh the ICNS. Use `EXPORT_PREVIEWS=1 swift test --filter Preview` to regenerate the two sample menu images.

图标源文件位于 `Resources/AppIcon.icon`。在包含 Icon Composer 的 Xcode 环境中运行 `./Scripts/icons.sh` 更新 ICNS。使用 `EXPORT_PREVIEWS=1 swift test --filter Preview` 重新生成两张菜单示例图。
