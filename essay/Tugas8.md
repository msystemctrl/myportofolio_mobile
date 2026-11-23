# Tugas 8

## [Pertanyaan Reflektif](https://pbp.cs.ui.ac.id/assignments/individual/tugas-8.html#pertanyaan-reflektif)

> 1. Jelaskan perbedaan antara Navigator.push(), Navigator.pushReplacement(), dan Navigator.pop(). Metode apa yang digunakan untuk membuka formulir dari kartu aksi? Jelaskan juga bagaimana opsi Home di drawer membawa pengguna kembali ke halaman utama.

`Navigator` mengelola halaman (*route*) sebagai sebuah tumpukan (*stack*)[^1]. Ketiga method berbeda dalam apa yang mereka lakukan pada tumpukan itu:

| Method | Efek pada stack | Akibatnya |
|---|---|---|
| `Navigator.push()` | Menambahkan route baru di atas route yang sedang tampil | Route lama tetap ada di bawahnya, sehingga pengguna bisa kembali |
| `Navigator.pushReplacement()` | Mengganti route teratas dengan route baru | Route lama dibuang, dan tombol kembali tidak membawa ke sana |
| `Navigator.pop()` | Membuang route teratas | Pengguna kembali ke route di bawahnya |

Untuk membuka formulir dari **kartu aksi**, saya memakai **`Navigator.push()`** (di `ItemCard`, dengan `MaterialPageRoute` yang membuat `ExperienceFormPage`). Alasannya, formulir adalah halaman "tambahan" di atas halaman utama, sehingga pengguna masih bisa kembali dengan tombol kembali bawaan perangkat atau tombol Back browser, dan halaman utama tidak perlu dibangun ulang dari nol.

**Opsi Home di drawer** memakai `Navigator.pushReplacement()` dengan `MaterialPageRoute` yang membuat `MyHomePage`. Halaman yang sedang tampil (misalnya formulir) diganti oleh halaman utama, sehingga pengguna sampai ke halaman utama tanpa meninggalkan formulir di tumpukan. Karena drawer adalah navigasi antar-menu utama (bukan alur "masuk lalu kembali"), mengganti route lebih tepat daripada menumpuknya. Ada satu catatan yang saya perhatikan: `pushReplacement()` hanya mengganti route teratas dan tidak membersihkan route di bawahnya. Jika formulir dibuka dari kartu (stack: halaman utama lalu formulir) kemudian pengguna memilih Home dari drawer, stack menjadi dua halaman utama (yang lama dan yang baru). Jika formulir dibuka dari drawer di halaman utama, stack tetap satu route, sehingga tidak ada halaman utama ganda.

> 2. Bagaimana susunan Scaffold, AppBar, dan Drawer membantu menjaga struktur halaman tetap konsisten? Berikan satu contoh penggunaan warna tema portofolio di lebih dari satu halaman.

`Scaffold` adalah kerangka standar sebuah halaman Material: ia menyediakan slot tetap untuk `appBar`, `drawer`, dan `body`, serta menjadi tempat `SnackBar` ditampilkan. Karena setiap halaman di aplikasi saya (halaman utama, formulir proyek, formulir Experience) dibangun dari kerangka yang sama, pengguna selalu menemukan bar atas di tempat yang sama, ikon menu yang sama di pojok kiri atas, dan isi halaman di area yang sama. `AppBar` memberi identitas halaman (judul dan warna), dan `Drawer` memberi jalur navigasi yang sama dari mana saja. Komponen drawer (`LeftDrawer`) hanya ditulis sekali di `widgets/left_drawer.dart` lalu dipasang di ketiga halaman dengan `drawer: const LeftDrawer()`. Jika opsi menu berubah, cukup satu file yang diubah dan semua halaman ikut berubah.

Contoh penggunaan warna tema portofolio di lebih dari satu halaman: warna navy `AppColors.ink` (`#293379`, warna `--ink` pada situs web saya) dipakai sebagai warna utama tema, sehingga `AppBar` halaman utama mengambilnya lewat `Theme.of(context).colorScheme.primary`. Warna yang sama ditulis eksplisit pada `AppBar` kedua formulir, pada latar `DrawerHeader`, dan pada tombol simpan di kedua formulir. Selain itu, latar krem situs (`AppColors.paper`) diatur satu kali di `ThemeData.scaffoldBackgroundColor`, sehingga semua `Scaffold` otomatis memakainya.

> 3. Mengapa tata letak tersebut dipilih untuk formulir? Jelaskan peran widget pengatur jarak dan widget penggulir ketika ruang layar terbatas.

Formulir saya disusun sebagai `Form` yang membungkus `SingleChildScrollView`, lalu `Column` dengan `crossAxisAlignment: CrossAxisAlignment.stretch`, dan setiap field dibungkus `Padding`. Alasannya:

- **`Column`** menyusun field secara vertikal sesuai urutan pengisian, yang merupakan pola paling alami untuk formulir di layar ponsel yang sempit. `CrossAxisAlignment.stretch` membuat setiap field melebar penuh sehingga mudah disentuh.
- **`Padding`** (widget pengatur jarak) memberi ruang di sekeliling tiap field, sehingga field tidak saling menempel, area sentuhnya lebih nyaman, dan pesan kesalahan di bawah field tidak berdempetan dengan field berikutnya.
- **`SingleChildScrollView`** (widget penggulir) memastikan seluruh isi tetap bisa dijangkau ketika ruang layar terbatas. Dengan lima field dan tombol simpan, tinggi formulir bisa melebihi layar ponsel, dan ruang yang tersisa lebih kecil lagi ketika papan ketik tampil. `Scaffold` mengecilkan area `body` saat papan ketik muncul, dan karena isinya bisa digulir, pengguna tetap bisa menggulir ke field terbawah dan tombol Simpan. Tanpa penggulir, Flutter menampilkan peringatan *"BOTTOM OVERFLOWED"* (garis kuning-hitam) dan bagian bawah formulir tidak dapat dijangkau. Properti `keyboardDismissBehavior: onDrag` juga menutup papan ketik ketika formulir digulir.

Tombol Simpan sengaja diletakkan di dalam `Column` yang sama (bukan di luar penggulir), sehingga ia selalu bisa dijangkau dengan menggulir, bahkan di layar sempit.

> 4. Apa peran GlobalKey<FormState>, validator, dan validate() saat tombol Simpan ditekan? Berikan satu contoh nilai yang ditolak oleh validasi dan jelaskan mengapa memilih jenis input atau papan ketik saja belum cukup.

- **`GlobalKey<FormState>`** (`_formKey`) adalah pegangan yang dipasang pada widget `Form` sehingga kode di luar `Form`, yaitu method `_save()`, bisa mengakses `FormState`-nya. Tanpa kunci ini, tombol Simpan tidak punya cara untuk memeriksa atau mengatur ulang isi form.
- **`validator`** adalah fungsi yang dipasang di tiap field. Ia menerima nilai field dan mengembalikan **pesan kesalahan** (teks) jika nilainya tidak sah, atau `null` jika sah. Aturannya berbeda per field: contohnya judul dan deskripsi wajib terisi, kategori wajib dipilih, dan URL thumbnail harus berformat `http(s)://`.
- **`validate()`** dipanggil lewat `_formKey.currentState!.validate()` ketika Simpan ditekan. Method ini menjalankan semua `validator`, menampilkan pesan kesalahan di bawah setiap field yang tidak sah, dan mengembalikan `true` hanya jika semuanya sah. Dialog ringkasan hanya ditampilkan jika hasilnya `true`.

Contoh nilai yang ditolak: judul yang berisi hanya spasi (`"   "`) ditolak dengan pesan *"Judul tidak boleh kosong!"* karena validator memeriksa `value.trim().isEmpty`. Contoh lain adalah URL thumbnail `abc` atau `javascript:alert(1)`, yang ditolak karena skemanya bukan `http` atau `https`.

Memilih jenis input atau papan ketik saja belum cukup karena itu hanya mengatur **tampilan dan kenyamanan pengisian**, bukan membatasi **isi** yang masuk. `TextInputType.url` hanya menampilkan susunan papan ketik yang mempermudah mengetik URL, tetapi pengguna tetap bisa mengetik `abc`, menempel (paste) teks apa pun, atau memakai papan ketik eksternal. Hanya `validator` yang benar-benar memeriksa nilainya. Itu juga sebabnya di backend Django saya validasi tetap dilakukan ulang di serializer (misalnya penolakan judul yang hanya berisi tag HTML), karena validasi di aplikasi hanya meningkatkan pengalaman pengguna dan tidak bisa dijadikan satu-satunya penjaga data.

## AI Disclosure

Dalam pengerjaan tugas ini, saya menggunakan Claude (Anthropic) sebagai pendamping dalam proses pengembangan. Saya terlebih dahulu mencoba memahami kebutuhan tugas dan mengimplementasikan kode secara mandiri berdasarkan tutorial serta struktur proyek yang sudah saya bangun sebelumnya. Setelah itu, saya meminta AI untuk meninjau kode yang telah saya buat dan memberikan penilaian apakah implementasi tersebut sudah sesuai dan cukup baik. Apabila AI menilai kode saya sudah tepat, saya mempertahankan implementasi tersebut tanpa perubahan. Namun, apabila AI memiliki pendapat atau pendekatan lain, saya tidak mengizinkannya untuk langsung mengubah kode, melainkan meminta penjelasan mengenai alasan, manfaat, dan kebutuhan dari perubahan yang disarankan. Dengan demikian, keputusan untuk menerima atau menolak setiap saran tetap berada di tangan saya.

AI juga saya manfaatkan untuk membantu memahami kesalahan, mengevaluasi struktur kode, serta memberikan penjelasan ketika terdapat konsep atau implementasi yang belum saya pahami. Seluruh proses implementasi, penyesuaian kode, dan pengujian tetap saya kerjakan dan verifikasi sendiri, termasuk menggunakan `flutter analyze` dan mencoba aplikasi melalui browser. Saya juga memastikan bahwa pemilihan field mengikuti model `Experience` pada backend Django, sedangkan warna dan komponen drawer tetap konsisten dengan tema yang telah saya bangun pada tugas sebelumnya.

Keterbatasan AI yang saya temukan adalah bahwa saran yang diberikan tidak selalu menjadi solusi terbaik atau paling sesuai dengan kondisi proyek. AI dapat mengusulkan pendekatan yang secara teknis masuk akal, tetapi belum tentu diperlukan atau sesuai dengan struktur implementasi yang sudah ada. Selain itu, AI tidak dapat sepenuhnya menggantikan penilaian langsung terhadap kenyamanan antarmuka, khususnya pada layar berukuran sempit dan ketika papan ketik ditampilkan. Oleh karena itu, saya tetap bertanggung jawab dalam mengevaluasi setiap saran, menentukan perubahan yang diperlukan, serta memastikan hasil akhir melalui pengujian secara mandiri.

## Referensi

- https://docs.flutter.dev/cookbook/forms/validation
- https://docs.flutter.dev/cookbook/navigation/navigation-basics
- https://api.flutter.dev/flutter/widgets/Navigator-class.html
- https://api.flutter.dev/flutter/widgets/Form-class.html
- https://api.flutter.dev/flutter/material/showDatePicker.html
- https://api.flutter.dev/flutter/material/Scaffold-class.html
- https://api.flutter.dev/flutter/widgets/SingleChildScrollView-class.html

[^1]: Navigator: widget yang mengelola sekumpulan halaman (*route*) sebagai tumpukan, dengan method seperti `push()`, `pop()`, dan `pushReplacement()`.
