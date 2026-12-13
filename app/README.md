# Tally

Tally’nin Flutter uygulaması (Drift v3 şifreli SQLite + Riverpod + Supabase adaptörleri). 10 tipli ölçümle kişisel ve kapalı grup takibi, IANA/DST kronometre, hedef/dinlenme jokeri/içgörü, bildirim kutusu, JSON/CSV dışa aktarma, CSV içe aktarma ve senkronizasyon motorunu içerir. İlk açılışta eski `SharedPreferences` (`tally_tracking_v1`) kayıtları tek işlemde Drift’e aktarılır ve kaynak korunur. Arayüz cihazın Türkçe veya İngilizce dilini ve açık/koyu temasını izler; uygulama içi dil/tema/birim/hafta başlangıcı seçimi destekler (desteklenmeyen diller Türkçeye döner).

> Kalan geliştirme, native yapılandırma ve yayın eksikleri için [canlı eksik listesine](../project-production/release/missing-items-checklist.md) bakın.

## Geliştirme

Bu dizinde Flutter 3.50.2 ve Dart 3.14.2 ile çalış (güncel taban: **`94/94` test yeşil**):

```sh
flutter pub get
flutter gen-l10n
dart format --output=none --set-exit-if-changed lib test integration_test
flutter analyze
flutter test

# Repo kökünde yerel veritabanı doğrulaması (Docker gerektirir)
bash ../supabase/verify-database.sh
```

Çeviri metinleri `lib/l10n/app_tr.arb` ve `lib/l10n/app_en.arb` dosyalarında. Değişiklikten sonra `flutter gen-l10n` çalıştır.

Drift şeması değişirse bu dizinde `dart run build_runner build` çalıştır. Sürüm çıktısını `dart run drift_dev schema dump lib/data/local/tracking_database.dart drift_schemas/` ile üret.

## Mobil hesap girişi

Supabase bağlı bir geliştirme derlemesinde herkese açık proje anahtarını kullan.

```sh
flutter run \
  --dart-define=TALLY_SUPABASE_URL=https://PROJECT_REF.supabase.co \
  --dart-define=TALLY_SUPABASE_PUBLISHABLE_KEY=sb_publishable_ORNEK \
  --dart-define=TALLY_CHANNEL=dev
```

Hesap akışı iOS ve Android'de etkinleşir. Supabase yönlendirme listesine yalnız ilgili ortamın callback adresini ekle. Geliştirme adresi `dev.tallyapp.tally://auth/dev/callback`. Diğer ortamlar `staging` ve `prod` yolunu kullanır. Mevcut hesaplar için e-posta şablonu `{{ .Token }}` ile kod göndermelidir. [Supabase e-posta kodu ayarları](https://supabase.com/docs/guides/auth/auth-email-passwordless)

## Xcode ve iOS

1. `app/` dizininde `flutter pub get` çalıştır, ardından `open ios/Runner.xcworkspace` komutuyla Xcode çalışma alanını aç. `flutter clean` sonrasında `flutter pub get` komutunu yeniden çalıştır. Bu komut Xcode derlemesinin kullandığı `.dart_tool/package_config.json` dosyasını üretir.
2. `Runner` şemasını ve kurulu bir iPhone simülatörünü seç. Çalıştırmak için **Product → Run**, yerel Xcode testi için **Product → Test** kullan.
3. Fiziksel iPhone ile test için `Runner → Signing & Capabilities` altında takımını seç.

Bu Mac'te Xcode 27.2 ve iOS 27.2 simülatör imajı kurulu. Yerel test için `iPhone 18 Pro` simülatörünü seçebilirsin.

**Xcode → Settings → Locations → Command Line Tools** altında kurulu Xcode sürümünü seç. macOS'un genel geliştirici aracı seçimini kontrol etmek için `env -u DEVELOPER_DIR xcode-select -p` çalıştır. Yol `/Library/Developer/CommandLineTools` ise iOS derleme alt süreçleri simülatör SDK'sını bulamaz. Terminal'den değiştirmek için `sudo xcode-select --switch /Applications/Xcode.app/Contents/Developer` komutunu kullan.

[Flutter iOS geliştirme rehberi](https://docs.flutter.dev/platform-integration/ios/setup)

## Android Studio

1. Flutter eklentisini etkinleştir, Flutter SDK yolunu ayarla ve **Open** ile bu `app/` dizinini aç.
2. **Device Manager** üzerinden mevcut bir emülatörü seç veya USB hata ayıklaması açık bir cihaz bağla.
3. `lib/main.dart` girişini Flutter olarak çalıştır. Gradle dosyalarını yerel Android projesi olarak incelemek için `android/` dizinini ayrı açabilirsin.

Bu Mac için Android Studio, Flutter ve Dart eklentileri kurulu. Device Manager'da `Tally_API_36` adlı Pixel 8 / Android 16 emülatörü var. Flutter, Android SDK yolunu ve Studio'nun JBR'sini kullanacak şekilde ayarlandı.

[Flutter Android geliştirme rehberi](https://docs.flutter.dev/platform-integration/android/setup?tab=virtual)

## Cihaz testi

Çalışan bir simülatör, emülatör veya telefonla aşağıdaki testi her platformda ayrı çalıştır:

```sh
flutter devices
flutter test integration_test/mobile_tracking_test.dart -d <cihaz-id>
```

Test geçici bir SQLite dosyasında özel takip oluşturmayı, kayıt ekleyip düzenlemeyi, günlük hedefi ve gönderim kuyruğunun yeniden açılışta korunmasını sınar.

Hesap deposu şifrelemesini ve yerel Keychain/Keystore erişimini ayrı cihaz testiyle doğrulayabilirsin.

```sh
flutter test integration_test/account_storage_test.dart -d <cihaz-id>
```

## Dağıtım derlemeleri

- iOS için Xcode’da dağıtım takımını ve App Store Connect’teki uygulama kimliğini seç. İmzalı arşiv üretmek için `flutter build ipa` kullan. [Flutter iOS dağıtım rehberi](https://docs.flutter.dev/deployment/ios)
- Android için `android/key.properties` dosyasına `storeFile`, `storePassword`, `keyAlias` ve `keyPassword` değerlerini yerelde ekle. `storeFile` göreliyse `android/` dizinine göre çözülür. Ardından `flutter build appbundle` ile Play Console için imzalı paket üret. Bu dosya yoksa release paketi imzasız üretilir. Debug derlemeleri standart geliştirme anahtarını kullanır. [Flutter Android dağıtım rehberi](https://docs.flutter.dev/deployment/android)

## Web önizlemesi

```sh
flutter run -d web-server --web-hostname 127.0.0.1 --web-port 8765
```

Tarayıcıdan `http://127.0.0.1:8765` adresini aç. Uygulama yüklendikten sonra bağlantı kesilse de kayıt ekleyebilirsin.
