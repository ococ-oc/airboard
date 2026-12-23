#!/usr/bin/env bash
# 一键生成 TrollStore 可直接安装的 AirBoard.ipa
# 需要 macOS + Xcode（无需 Apple ID、无需开发者账号、无需 7 天重签）
set -e
cd "$(dirname "$0")"

echo "[1/5] 检查 xcodegen"
if ! command -v xcodegen >/dev/null 2>&1; then
    brew install xcodegen
fi

echo "[2/5] 准备蓝牙 UUID 数据库"
for file in company_ids service_uuids; do
    if [ ! -f "BTRemote/Resources/$file.json" ]; then
        curl -fsSL -o "BTRemote/Resources/$file.json" \
            "https://raw.githubusercontent.com/NordicSemiconductor/bluetooth-numbers-database/master/v1/$file.json"
    fi
done

echo "[3/5] 生成 Xcode 工程"
xcodegen generate

echo "[4/5] 编译 iOS Release（免签名）"
xcodebuild \
    -project BTRemote.xcodeproj \
    -scheme BTRemote \
    -configuration Release \
    -sdk iphoneos \
    -destination "generic/platform=iOS" \
    -derivedDataPath .build/DerivedData \
    CODE_SIGNING_ALLOWED=NO \
    build

echo "[5/5] 打包 IPA"
APP=".build/DerivedData/Build/Products/Release-iphoneos/BTRemote.app"
BIN="$APP/BTRemote"
rm -rf .build/Payload AirBoard.ipa
mkdir -p .build/Payload
cp -R "$APP" .build/Payload/

if command -v ldid >/dev/null 2>&1; then
    ldid -S ".build/Payload/BTRemote.app/BTRemote"
else
    echo "    未安装 ldid，使用 ad-hoc codesign（可先 brew install ldid）"
    codesign --force --sign - ".build/Payload/BTRemote.app"
fi

(cd .build && /usr/bin/zip -qry ../AirBoard.ipa Payload)

echo ""
echo "✅ 已生成 AirBoard.ipa"
echo "   把 IPA 传到 iPhone，打开后选择「用 TrollStore 打开」即可永久安装。"
