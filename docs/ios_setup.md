# iOS Setup & Build Guide – KKV Cotton Customer App

## 1. Prerequisites
- **macOS**: Sonoma 14+ or Ventura 13+
- **Xcode**: 15.0+ with iOS 17 SDK installed
- **CocoaPods**: `1.14.0+`
- **Ruby**: 3.2+

## 2. Podfile & Architecture Configuration

In `ios/Podfile`, configure platform target and enable modular headers:

```ruby
platform :ios, '13.0'

# CocoaPods analytics sends network stats. Uncomment to disable.
ENV['COCOAPODS_DISABLE_STATS'] = 'true'

project 'Runner', {
  'Debug' => :debug,
  'Profile' => :release,
  'Release' => :release,
}

target 'Runner' do
  use_frameworks!
  use_modular_headers!

  flutter_install_all_ios_pods File.dirname(File.realpath(__FILE__))
  
  target 'RunnerTests' do
    inherit! :search_paths
  end
end

post_install do |installer|
  installer.pods_project.targets.each do |target|
    flutter_additional_ios_build_settings(target)
    target.build_configurations.each do |config|
      config.build_settings['IPHONEOS_DEPLOYMENT_TARGET'] = '13.0'
    end
  end
end
```

## 3. Info.plist Configuration

In `ios/Runner/Info.plist`, ensure standard network configurations and app name are set:

```xml
<key>CFBundleDisplayName</key>
<string>KKV Cotton</string>
<key>CFBundleName</key>
<string>kkvcotton_customer</string>
<key>NSAppTransportSecurity</key>
<dict>
    <key>NSAllowsArbitraryLoads</key>
    <true/> <!-- Enable during dev for local Spring Boot testing -->
</dict>
```

## 4. Local Simulator & Device Testing

```bash
cd ios
pod install --repo-update
cd ..

# Run on iOS Simulator
flutter run -d iPhone --dart-define=API_BASE_URL=http://localhost:8080/api/v1
```

## 5. App Store Archive & IPA Generation

```bash
# Generate signed iOS archive
flutter build ipa --release --export-options-plist=ios/ExportOptions.plist
```
