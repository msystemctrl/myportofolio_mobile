# Tugas 9

## Pertanyaan Reflektif

> 1. Mengapa kita menggunakan `@JsonSerializable(fieldRename: FieldRename.snake)` dan `@JsonKey(includeToJson: false)` alih-alih mengirim objek `Map<String, dynamic>` mentah langsung dari widget? Jelaskan satu bug yang dicegah atau dapat dicegah oleh pendekatan ini pada model bagianmu.

Pada bagian Experience, data dari DRF diterima sebagai JSON dan harus diubah menjadi objek Dart (*deserialisasi*), lalu diubah kembali menjadi JSON saat dikirim lewat POST (*serialisasi*)[^1]. Jika `Map<String, dynamic>` mentah dipakai langsung dari widget, setiap kunci JSON ditulis tangan sebagai string. Compiler tidak bisa memeriksa string tersebut, sehingga salah ketik baru ketahuan saat aplikasi berjalan, dan sering kali tidak ketahuan sama sekali. Dengan kelas model `Experience`, nama field diperiksa compiler, dan kode konversinya dihasilkan otomatis oleh `build_runner` ke `experience.g.dart`.

| Anotasi | Fungsi pada model `Experience` |
|---|---|
| `@JsonSerializable(fieldRename: FieldRename.snake)` | Memetakan field Dart berbentuk camelCase ke kunci snake_case milik DRF, misalnya `endedAt` menjadi `ended_at`, `categoryDisplay` menjadi `category_display`, dan `appreciationCount` menjadi `appreciation_count` |
| `@JsonKey(includeToJson: false)` | Mengeluarkan field yang dihitung server dari body POST: `id`, `started_at`, `category_display`, `is_ongoing`, dan `appreciation_count` |
| Nilai default pada constructor (`thumbnail = ''`, `isOngoing = false`) | Membuat deserialisasi tetap berhasil ketika kunci tidak ada atau bernilai `null` |

Satu bug yang dicegah: `ended_at` menandai kapan sebuah pengalaman selesai, dan `null` berarti masih berlangsung. Jika kuncinya ditulis manual sebagai `'endedAt'`, serializer DRF tidak mengenalnya dan **mengabaikannya tanpa error**. Pengalaman yang seharusnya sudah selesai akan tersimpan dengan `ended_at` kosong dan tampil sebagai "Masih berlangsung", padahal responsnya tetap `201 Created`, sehingga kesalahan itu hampir tidak terlihat. Dengan `FieldRename.snake`, kunci yang dikirim selalu `ended_at`. Pada sisi lain, `includeToJson: false` pada `id` mencegah `"id": null` ikut terkirim ke server. Nilai `id` selalu dibuat Django (UUID), sehingga klien tidak seharusnya mengirimnya.

> 2. Mengapa `Future` yang diteruskan ke `FutureBuilder` harus diinisialisasi di dalam `initState()` alih-alih langsung di dalam `build()`, dan mengapa `ApiClient` sebaiknya melempar `ApiException` daripada mengembalikan `null` pada respons HTTP non-2xx?

**`initState()` versus `build()`.** `build()` dapat dipanggil berkali-kali tanpa kendali kita: saat `setState`, saat papan ketik muncul, saat layar diputar, atau saat tema berubah. Jika `getExperiences()` dipanggil di dalam `build()`, setiap pemanggilan membuat `Future` baru, yang berarti request HTTP baru. `FutureBuilder` juga melihat `Future` yang berbeda dari sebelumnya sehingga kembali ke status `waiting`, dan akibatnya spinner berkedip serta server menerima request berulang. `initState()` hanya dipanggil **sekali** per layar. Pada `ExperienceListScreen`, `Future` dibuat di sana, disimpan di `_experiencesFuture`, dan baru diganti secara sengaja lewat `setState` ketika pengguna menarik layar (*pull-to-refresh*) atau menekan Retry.

**`ApiException` versus `null`.** `ApiClient` menyaring semua respons lewat satu method yang melempar `ApiException(statusCode, message)` bila statusnya bukan 2xx atau bila tidak ada koneksi. Keunggulannya dibandingkan mengembalikan `null`:

| Aspek | Mengembalikan `null` | Melempar `ApiException` |
|---|---|---|
| Penyebab kegagalan | Hilang: 401, 403, 404, 5xx, dan offline tampak sama | Tersimpan di `statusCode` dan `message` |
| Reaksi UI | Tidak bisa dibedakan | Bisa bercabang: 401 menghapus sesi dan membuka login, kode lain menampilkan SnackBar |
| Pengecekan | Setiap pemanggil harus memeriksa `null` dan mudah lupa | Cukup `try`/`on ApiException`, atau `snapshot.hasError` di `FutureBuilder` |
| Error terlewat | Dapat berujung pada *null pointer* di tempat lain | Tidak bisa diabaikan diam-diam |

Pada form Experience, hal ini dipakai langsung: ketika POST membalas 401 (token sudah dicabut), `AuthState.logout()` dipanggil, SnackBar "Sesi berakhir" ditampilkan, dan layar login dibuka lagi. Pesan yang ditampilkan juga dipetakan dari status code ke kalimat yang ramah pengguna, bukan `response.body` mentah yang dapat memuat halaman error HTML atau jejak kesalahan server ketika `DEBUG=True`.

> 3. Bandingkan `SessionAuthentication` milik Django (dari Tutorial 04/07) dengan `TokenAuthentication` milik DRF (dari Tutorial 10). Mengapa `myportfolio_mobile` menggunakan `TokenAuthentication` sementara `SessionAuthentication` tetap diaktifkan pada backend Django?

| | `SessionAuthentication` | `TokenAuthentication` |
|---|---|---|
| Identitas pengguna | Cookie `sessionid`; data sesi disimpan di server (tabel `django_session`) | Header `Authorization: Token <key>`; token disimpan di tabel `authtoken_token` |
| Siapa yang mengurus | Browser mengirim cookie secara otomatis | Klien mengirim header secara eksplisit di setiap request |
| CSRF | Wajib pada metode tulis (cookie dan token CSRF) | Tidak diperlukan, karena token tidak dikirim otomatis oleh browser |
| Cocok untuk | Halaman web pada domain yang sama | Aplikasi mobile dan klien lintas platform |
| Mencabut akses | Menghapus sesi / logout web | Menghapus token (`/api/v1/auth/logout/` membalas 204) |

Paket `http` di Flutter tidak mengelola cookie dan token CSRF seperti browser. Alur session akan menuntut penyimpanan cookie dan pengambilan token CSRF secara manual, dan itu rumit serta rapuh, terutama pada Flutter Web yang lintas origin. Dengan token, aplikasi cukup menyimpan satu string di `AuthState`, lalu menambahkannya ke header pada request yang membutuhkan autentikasi.

`SessionAuthentication` tetap diaktifkan karena backend yang sama masih melayani situs web Django, Django Admin, dan beberapa endpoint (misalnya `star` dan `appreciate`) yang bergantung pada login berbasis session. Menghapusnya akan merusak situs web.

Urutan pada `DEFAULT_AUTHENTICATION_CLASSES` juga penting. DRF menjawab permintaan tanpa kredensial dengan **401** hanya jika kelas autentikasi pertama menyediakan header `WWW-Authenticate`; `TokenAuthentication` menyediakannya, sedangkan `SessionAuthentication` tidak dan akan menghasilkan **403**. Karena itu `TokenAuthentication` ditempatkan lebih dulu, dan pada view Experience dipasang `@authentication_classes([TokenAuthentication, SessionAuthentication])`. Kode 401 inilah yang dipakai Flutter untuk menghapus sesi dan meminta login ulang. Tanpa penambahan itu, view Experience yang sebelumnya hanya menerima session akan menolak POST dari Flutter.

> 4. Jelaskan peran job `build` (`very_good_workflows`) dan `build_apk` dalam pipeline `.github/workflows/main.yaml` milikmu (termasuk pemeriksaan apa saja yang dijalankan `very_good_workflows` di balik layar). Mengapa berkas `*.g.dart` dimasukkan ke `.gitignore` meskipun CI membutuhkannya untuk menganalisis dan membangun aplikasi?

Pipeline ini adalah pasangan **CI** (*continuous integration*: memeriksa bahwa kode sehat) dan **CD** (*continuous delivery*: menghasilkan artefak yang siap dipakai)[^2], dan dipicu pada `push` ke `main` serta pada `pull_request`.

**Job `build` (CI)** memanggil workflow `VeryGoodOpenSource/very_good_workflows` (`flutter_package.yml@v2`). Di balik layar, workflow tersebut menjalankan secara berurutan:

1. checkout repositori dan menyiapkan Flutter,
2. `flutter pub get`,
3. perintah `setup` yang kita isi, yaitu `dart run build_runner build`, agar berkas `*.g.dart` tersedia,
4. pemeriksaan pemformatan (`dart format --set-exit-if-changed`),
5. analisis statis (`flutter analyze`),
6. pengujian beserta pengumpulan cakupan (*coverage*),
7. pengecekan ambang `min_coverage`. Nilainya diset `0` karena kita belum menulis pengujian, dan `**/*.g.dart` dikecualikan dari perhitungan.

Bila salah satu langkah gagal, job menjadi merah dan job berikutnya tidak berjalan.

**Job `build_apk` (CD)** memakai `needs: build`, sehingga hanya berjalan jika `build` sukses. Job ini menyiapkan Flutter, menjalankan `flutter pub get` dan `build_runner`, lalu `flutter build apk --release`. Bila variabel repositori `API_BASE_URL` terisi, nilainya diteruskan sebagai `--dart-define=API_BASE_URL=...` agar APK mengarah ke backend yang sudah di-deploy. Pada akhirnya `app-release.apk` diunggah sebagai artefak `app-release-apk` yang dapat diunduh dari halaman run GitHub Actions.

**Mengapa `*.g.dart` ada di `.gitignore`.** Berkas `*.g.dart` adalah **hasil turunan** dari kelas model. Jika ikut di-commit:

- diff menjadi penuh kode hasil generator yang bukan ditulis oleh kita,
- berpotensi menimbulkan konflik merge pada berkas yang sebenarnya bisa dibuat ulang,
- berkas bisa **tidak sinkron** dengan model asli bila lupa digenerate ulang setelah model berubah.

CI tetap bisa menganalisis dan membangun aplikasi karena langkah `build_runner` menghasilkan ulang berkas itu pada setiap run, sehingga satu-satunya sumber kebenaran adalah kelas modelnya. Berkas yang sama juga dikecualikan dari analyzer (`exclude: "**/*.g.dart"` di `analysis_options.yaml`) dan dari perhitungan coverage, karena bukan kode yang kita tulis. Konsekuensinya, setelah meng-clone repositori, `dart run build_runner build` harus dijalankan lebih dulu, dan hal ini sudah dicantumkan pada instruksi setup di `README.md`.

## AI Disclosure

Dalam pengerjaan tugas ini, saya menggunakan Claude (Anthropic) melalui claude.ai. Namun tetap kerjakan sendiri seluruh proses penerapan dan verifikasi. Saya juga membagi perubahan menjadi beberapa commit dengan pesan yang deskriptif.

Keterbatasan AI yang saya temukan adalah AI tidak dapat menjalankan Flutter atau Dart sehingga kode yang diberikan belum pernah dikompilasi, dan kebenarannya baru terbukti setelah saya menjalankan analyzer, pengujian manual, dan CI. Beberapa saran awal juga keliru dan harus dikoreksi dari hasil percobaan saya, perintah aktivasi virtual environment di PowerShell salah sintaks, flag `--delete-conflicting-outputs` ternyata sudah tidak dipakai pada versi `build_runner` yang terpasang. Selain itu, build APK di CI sempat gagal karena Flutter versi terbaru mensyaratkan Android Gradle Plugin yang lebih baru daripada yang dipakai proyek, dan perbaikannya baru dapat dipastikan lewat run CI berikutnya. Karena itu setiap saran saya tinjau dan uji sebelum di-commit, dan tanggung jawab atas hasil akhir tetap ada pada saya.

## Referensi

- https://docs.flutter.dev/data-and-backend/serialization/json
- https://pub.dev/documentation/json_annotation/latest/json_annotation/JsonKey-class.html
- https://docs.flutter.dev/cookbook/networking/fetch-data
- https://docs.flutter.dev/cookbook/networking/send-data
- https://api.flutter.dev/flutter/widgets/FutureBuilder-class.html
- https://api.flutter.dev/flutter/material/RefreshIndicator-class.html
- https://www.django-rest-framework.org/api-guide/authentication/
- https://github.com/VeryGoodOpenSource/very_good_workflows
- https://docs.github.com/en/actions/using-workflows/storing-workflow-data-as-artifacts

[^1]: Serialisasi: mengubah objek Dart menjadi format yang dapat dikirim (JSON). Deserialisasi: kebalikannya, mengubah JSON dari server menjadi objek Dart.
[^2]: CI/CD: praktik menjalankan pemeriksaan otomatis setiap kali kode berubah (CI) dan menghasilkan artefak yang siap didistribusikan secara otomatis (CD), dalam proyek ini lewat GitHub Actions.