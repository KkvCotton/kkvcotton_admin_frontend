# Android Setup & Build Guide – KKV Cotton Customer App

## 1. Prerequisites
- **Flutter SDK**: `^3.13.5` or higher
- **Android Studio**: Hedgehog / Iguana / Jellyfish with Android SDK 34
- **Java Development Kit (JDK)**: OpenJDK 17 or 21
- **Gradle Version**: 8.0+

## 2. Android Manifest Configuration

Ensure `android/app/src/main/AndroidManifest.xml` includes the necessary network permissions for API communication and payment processing:

```xml
<manifest xmlns:android="http://schemas.android.com/apk/res/android"
    package="com.kkvcotton.customer">

    <!-- Mandatory Permissions -->
    <uses-permission android:name="android.permission.INTERNET"/>
    <uses-permission android:name="android.permission.ACCESS_NETWORK_STATE"/>

    <application
        android:label="KKV Cotton"
        android:name="${applicationName}"
        android:icon="@mipmap/ic_launcher"
        android:usesCleartextTraffic="true"> <!-- Allowed for localhost/dev backend testing -->
        
        <activity
            android:name=".MainActivity"
            android:exported="true"
            android:launchMode="singleTop"
            android:theme="@style/LaunchTheme"
            android:configChanges="orientation|keyboardHidden|keyboard|screenSize|smallestScreenSize|locale|layoutDirection|fontScale|screenLayout|density|uiMode"
            android:hardwareAccelerated="true"
            android:windowSoftInputMode="adjustResize">
            
            <intent-filter>
                <action android:name="android.intent.action.MAIN"/>
                <category android:name="android.intent.category.LAUNCHER"/>
            </intent-filter>

            <!-- Deep linking for order tracking and catalog navigation -->
            <intent-filter android:autoVerify="true">
                <action android:name="android.intent.action.VIEW" />
                <category android:name="android.intent.category.DEFAULT" />
                <category android:name="android.intent.category.BROWSABLE" />
                <data android:scheme="https" android:host="kkvcotton.com" />
            </intent-filter>
        </activity>
    </application>
</manifest>
```

## 3. Local Development & Testing

To launch the customer application on an Android emulator or connected device:

```bash
# Verify attached devices
flutter devices

# Run on target Android device
flutter run -d android --dart-define=API_BASE_URL=http://10.0.2.2:8080/api/v1
```
*(Note: Android emulators map `localhost:8080` to `10.0.2.2:8080`)*

## 4. Release Build & App Bundle Generation

To generate an optimized release APK and Android App Bundle (`.aab`) for Google Play Store distribution:

```bash
# 1. Clean build cache
flutter clean
flutter pub get

# 2. Build release AAB
flutter build appbundle --release --dart-define=API_BASE_URL=https://api.kkvcotton.com/api/v1

# 3. Build standalone universal APK
flutter build apk --release --split-per-abi
```
Artifacts are generated in `build/app/outputs/bundle/release/app-release.aab`.
