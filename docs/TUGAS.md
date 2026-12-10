# Product Requirements Document (PRD)
## Aplikasi Mobile Katalog & Manajemen Produk Berbasis Role (Flutter)

**Versi Dokumen:** 1.1 (Diselaraskan dengan Mola Store REST API)  
**Platform:** Mobile (Android / iOS) - Flutter (Dart)  
**Backend API:** Mola Store REST API (Laravel 13) - `https://mola.forloop.my.id/api`  
**Arsitektur:** MVVM (*Model - View - ViewModel*) dengan pola `View -> ViewModel -> Repository -> Service`  
**Status:** Siap Integrasi API  

---

## 1. Ringkasan Proyek

### 1.1 Latar Belakang
Proyek ini merupakan pengembangan aplikasi mobile berbasis **Flutter** yang mengintegrasikan layanan **Mola Store REST API** (`https://mola.forloop.my.id/api`) berbasis Laravel 13. Aplikasi dirancang untuk menerapkan pengolahan data berbasis JSON, pengelolaan siklus HTTP Request dan Response beserta header wajib `api-key`, autentikasi berbasis *Bearer Token* (Laravel Sanctum), penyimpanan sesi lokal menggunakan `shared_preferences`, serta pemisahan hak akses berdasarkan peran pengguna (*Role-Based Access Control*).

### 1.2 Tujuan Utama
1. Menyediakan pengalaman menjelajah, mencari, memfilter, dan melihat detail produk yang ringan dan responsif bagi pengguna (**Customer**) menggunakan mekanisme *pagination & infinite scroll*.
2. Menyediakan fitur pengelolaan katalog produk penuh (**CRUD**: Tambah, Lihat, Ubah, Hapus) khusus untuk pengelola (**Admin**).
3. Menerapkan mekanisme sesi yang aman dan mulus melalui **Smart Splash Screen** agar pengguna tidak perlu login ulang selama token masih valid.
4. Membangun basis kode yang rapi, terstruktur, dan mudah dikerjakan secara paralel oleh tim melalui arsitektur **MVVM + Repository + Service** dan **Modular Design System**.

### 1.3 Ruang Lingkup (Scope)
* **In-Scope (Wajib Praktikum):**
  * Autentikasi: Register (`POST /register`), Login (`POST /login`), Logout (`POST /logout`).
  * Smart Splash Screen berbasis verifikasi sesi (`GET /profile`).
  * Manajemen Profil: Lihat & Edit Profil (`GET/PUT /profile`), Upload & Hapus Avatar (`POST/DELETE /profile/avatar`).
  * Katalog Produk: List dengan Pagination/Infinite Scroll (`GET /products`), Search (`GET /products/search`), Filter per Kategori (`GET /products/category/{categoryId}`), dan Detail Produk (`GET /products/{id}`).
  * Manajemen Produk CRUD khusus Admin (`POST/PUT/DELETE /products`).
  * Penyimpanan token lokal (`shared_preferences`), animasi lokal berbasis **LottieFiles**, arsitektur MVVM + Repository + Service, dan Modular Design System.
* **Optional Scope (Prioritas Kedua):**
  * Katalog Kategori Public (`GET /categories`, `GET /categories/{id}`) dan CRUD Kategori khusus Admin (`POST/PUT/DELETE /categories`).
  * Modul ekstra yang tersedia di Mola Store API bila tim ingin menambahkan nilai lebih: **Cart** (`/cart`, `/cart/items`), **Histories** (`/histories`), dan **Notifications** (`/notifications`).
* **Out-of-Scope:** Transaksi pembayaran (*payment gateway*) dan notifikasi push *real-time* (FCM).

---

## 2. Pengguna & Matriks Hak Akses (RBAC)

Berdasarkan kontrak Mola Store REST API, aplikasi memiliki dua nilai peran (`role`) utama:

1. **`customer` (Customer / Pengguna Umum):** Peran default yang diberikan server saat pengguna mendaftar lewat `POST /register`. Memiliki izin baca (*read-only*) terhadap data produk dan kategori, serta dapat mengelola profil dan avatar akunnya sendiri.
2. **`admin` (Admin / Pengelola):** Memiliki seluruh akses `customer` ditambah izin penuh untuk membuat, memperbarui, dan menghapus data produk (serta kategori jika diimplementasikan).

### Matriks Hak Akses Fitur

| Modul | Fitur | Operasi API | Customer | Admin | Keterangan |
| :--- | :--- | :---: | :---: | :---: | :--- |
| **Auth** | Register | `POST /register` | Ya | Ya | Header `api-key` saja (menghasilkan role `customer`) |
| **Auth** | Login | `POST /login` | Ya | Ya | Header `api-key`, menghasilkan `token` Sanctum |
| **Auth** | Logout | `POST /logout` | Ya | Ya | Header `api-key` + Bearer Token (body kosong) |
| **Profile** | Lihat Profil | `GET /profile` | Ya | Ya | Header `api-key` + Bearer Token (mengembalikan `user` & `profile`) |
| **Profile** | Ubah Profil | `PUT /profile` | Ya | Ya | Header `api-key` + Bearer Token (mendukung update parsial) |
| **Profile** | Upload Avatar | `POST /profile/avatar` | Ya | Ya | `multipart/form-data` field `avatar` (maks 2 MB) |
| **Profile** | Hapus Avatar | `DELETE /profile/avatar` | Ya | Ya | Menghapus foto profil akun yang login |
| **Product** | Daftar Produk (Pagination & Filter) | `GET /products` | Ya | Ya | Header `api-key`, 10 item per halaman |
| **Product** | Pencarian Produk | `GET /products/search` | Ya | Ya | Query `keyword` (min 2 karakter) + *debounce* |
| **Product** | Produk per Kategori | `GET /products/category/{categoryId}` | Ya | Ya | Filter daftar produk berdasarkan ID kategori |
| **Product** | Detail Produk | `GET /products/{id}` | Ya | Ya | Menampilkan informasi lengkap produk |
| **Product** | Tambah Produk | `POST /products` | Tidak | Ya | Wajib Admin Token (JSON atau `multipart/form-data`) |
| **Product** | Ubah Produk | `PUT /products/{id}` | Tidak | Ya | Wajib Admin Token (`POST` + `_method=PUT` jika ganti gambar) |
| **Product** | Hapus Produk | `DELETE /products/{id}` | Tidak | Ya | Wajib Admin Token (dengan dialog konfirmasi) |
| **Category** *(Opsional)* | Daftar & Detail Kategori | `GET /categories`, `GET /categories/{id}` | Ya | Ya | Header `api-key`, mendukung `?page=` |
| **Category** *(Opsional)* | Tambah, Ubah, Hapus Kategori | `POST`, `PUT`, `DELETE` | Tidak | Ya | Wajib Admin Token; hapus ditolak jika masih punya produk |

---

## 3. Spesifikasi Fungsional & Alur Layar

### 3.1 Splash Screen (Smart Gatekeeper) - *Halaman Wajib*
Splash Screen berfungsi sebagai gerbang inisialisasi aplikasi yang bekerja di latar belakang:
1. Menampilkan animasi **LottieFiles** (branding/logo) dari aset lokal.
2. Membaca `access_token` yang tersimpan di `shared_preferences`.
3. **Skenario Pengambilan Keputusan:**
   * **Token tidak ditemukan:** Arahkan langsung ke halaman **Login** (clear navigation stack).
   * **Token ditemukan:** Kirim request verifikasi ke `GET /profile` dengan header `api-key` dan `Authorization: Bearer {token}`.
     * **Valid (`200 OK`):** Baca properti `data.user.role` dari response server.
       * Jika `admin` -> arahkan ke **Admin Dashboard**.
       * Jika `customer` (atau nilai selain `admin`) -> arahkan ke **User Home (Katalog Produk)**.
     * **Tidak Valid / Kedaluwarsa (`401 Unauthorized`):** Hapus token dari `shared_preferences`, lalu arahkan ke halaman **Login** disertai pesan bahwa sesi telah berakhir.
     * **Gagal Koneksi / Timeout:** Jangan menghapus token lokal. Tampilkan state *offline* (animasi Lottie) beserta tombol **"Coba Lagi"** agar pengguna tidak dipaksa login ulang saat jaringan bermasalah.

### 3.2 Halaman Login - *Halaman Wajib*
* **Komponen:** Input Email, Input Password (dengan fitur *show/hide*), tombol Login, dan tautan menuju halaman Register.
* **Validasi:** Memastikan seluruh kolom terisi dan format email valid sebelum mengirim request `POST /login` dengan body `{"email": ..., "password": ...}`.
* **Catatan Kontrak API Login:** Response `POST /login` mengembalikan `data.token`, `data.token_type`, dan `data.user` (`id`, `name`, `email`) **tanpa properti `role`**. Oleh karena itu, setelah menyimpan `data.token` ke `shared_preferences`, aplikasi **wajib** memanggil `GET /profile` untuk membaca `data.user.role` sebelum menentukan halaman tujuan.
* **Alur Sukses:** Menyimpan `token` (dan info `user` + `role`) ke `shared_preferences`, kemudian berpindah ke halaman utama sesuai role (`Admin Dashboard` atau `User Home`) sambil menghapus riwayat navigasi sebelumnya (*clear navigation stack*).

### 3.3 Halaman Register - *Halaman Wajib*
* **Komponen:** Input Nama Lengkap (`name`), Email (`email`), Nomor HP (`phone`), Password (`password` dengan *show/hide*), Konfirmasi Password (`password_confirmation` dengan *show/hide*), tombol Daftar, dan tautan kembali ke Login.
* **Validasi:** Memastikan seluruh field wajib terisi, format email valid, panjang nomor HP wajar, panjang password minimal 8 karakter, dan konfirmasi password cocok.
* **Catatan Kontrak API Register:** Request dikirim ke `POST /register` dengan body `name`, `email`, `phone`, `password`, `password_confirmation`. Response sukses mengembalikan `data.user` dengan `role: "customer"` **tanpa token**.
* **Alur Sukses:** Menampilkan umpan balik sukses (animasi Lottie sekali putar atau notifikasi singkat), lalu mengarahkan pengguna ke halaman **Login**.

### 3.4 Halaman Profile & Logout - *Halaman Wajib*
* **Tampilan Profil (`GET /profile`):**
  * Mengambil `data.user` (`id`, `name`, `email`, `phone`, `role`) dan `data.profile` (`full_name`, `gender`, `birth_date`, `avatar`, `address`, `city`, `province`, `postal_code`).
  * Menampilkan foto avatar (fallback inisial/placeholder jika `avatar` bernilai `null`), nama lengkap, email, nomor HP, info alamat/biodata bila tersedia, dan lencana (*badge*) peran (`Admin` atau `Customer`).
* **Edit Profil (`PUT /profile`):** Menyediakan halaman/modal untuk mengubah informasi akun dan profil (`name`, `phone`, `full_name`, `gender`, `birth_date`, `address`, `city`, `province`, `postal_code`). API mendukung pengiriman field secara parsial disertai indikator loading dan status berhasil/gagal.
* **Update & Hapus Avatar:**
  * **Upload (`POST /profile/avatar`):** Pengguna memilih gambar dari galeri atau kamera perangkat. Validasi sisi klien menerima format `jpg`, `jpeg`, `png`, dan `webp` dengan ukuran maksimal **2 MB**. Dikirim sebagai `multipart/form-data` dengan nama field **`avatar`**. *(Penting: jangan mengeset header `Content-Type: application/json` secara manual saat upload file agar HTTP client membentuk `boundary` multipart dengan benar).*
  * **Hapus (`DELETE /profile/avatar`):** Menyediakan opsi hapus foto profil dengan dialog konfirmasi, lalu kembali ke avatar inisial default setelah sukses.
* **Fitur Logout (`POST /logout`):**
  * Memunculkan dialog konfirmasi sebelum keluar.
  * Memanggil endpoint `POST /logout` dengan body kosong dan header `api-key` + `Authorization: Bearer {token}`.
  * Menghapus seluruh data sesi di `shared_preferences` (wajib tetap dibersihkan secara lokal meskipun request ke server gagal agar pengguna tidak terjebak).
  * Mengarahkan kembali ke halaman **Login** dan membersihkan *navigation stack*.

### 3.5 Katalog Produk (Customer & Admin)
* **Daftar Produk (`GET /products`):**
  * Menampilkan kartu produk berisi gambar, nama, harga (diformat Rupiah), stok, dan nama kategori dalam format *List* atau *Grid 2 Kolom*.
  * Mendukung parameter query opsional: `search`, `category_id`, `min_price`, `max_price`, dan `page`.
* **Pencarian Produk (`GET /products/search?keyword=...`):**
  * Menggunakan kolom pencarian dengan teknik **debounce** (jeda 400-500 ms setelah pengguna berhenti mengetik) dan aturan minimal **2 karakter** sesuai spesifikasi API untuk mencari nama, SKU, dan deskripsi.
  * Menampilkan animasi Lottie *Empty State* apabila tidak ada produk yang cocok.
* **Filter per Kategori (`GET /products/category/{categoryId}` atau `?category_id=`):** Memuat daftar produk sesuai kategori yang dipilih.
* **Detail Produk (`GET /products/{id}`):** Menampilkan gambar ukuran penuh, nama produk, kategori, SKU, harga, stok, berat (`weight`), status aktif (`is_active`), dan deskripsi lengkap.
* **Catatan Penting Parsing & Gambar Produk dari Live API:**
  1. Nilai `price` dan `weight` pada response JSON dikirim server sebagai **`String` desimal** (contoh: `"7500000.00"`, `"1450.00"`), bukan angka `int`/`double` murni. Model wajib melakukan parsing aman (`double.tryParse(...)`).
  2. Gambar produk dan kategori bawaan server menggunakan URL berformat **`.svg`** (contoh: `https://mola.forloop.my.id/storage/products/laptop-asus-vivobook-14.svg`), sedangkan gambar unggahan baru bisa berupa raster (`.jpg`/`.png`/`.webp`). Karena `Image.network` bawaan Flutter tidak mendukung SVG, widget gambar produk wajib mendeteksi ekstensi `.svg` (memakai `flutter_svg`) dan memakai `Image.network` untuk format raster, lengkap dengan placeholder saat gagal muat.

### 3.6 Manajemen Produk CRUD (Khusus Admin)
* **Admin Dashboard / List Produk:** Menampilkan daftar produk yang dilengkapi tombol aksi cepat: tombol **Tambah** (*Floating Action Button*), tombol **Edit**, dan tombol **Hapus** pada setiap item produk.
* **Form Tambah (`POST /products`) & Edit Produk (`PUT /products/{id}`):**
  * Menggunakan satu halaman form yang dapat dipakai ulang (*reusable*) untuk mode Tambah maupun Edit.
  * Field sesuai kontrak API: `category_id` (dropdown dari `GET /categories`), `name`, `slug` (dapat di-generate otomatis dari `name` dan tetap bisa diedit), `sku`, `description`, `price`, `stock`, `weight`, `is_active`, dan opsional file `image`.
  * Pada mode Edit, seluruh kolom otomatis terisi data produk saat ini (*pre-filled*).
  * **Aturan Upload Gambar saat Edit:** Untuk update teks tanpa ganti gambar gunakan `PUT /products/{id}` (JSON). Jika Admin memilih file gambar baru (`image`), gunakan request **`POST /products/{id}`** dengan `multipart/form-data` yang menyertakan field **`_method=PUT`** sesuai konvensi Laravel.
* **Hapus Produk (`DELETE /products/{id}`):**
  * Wajib menampilkan dialog konfirmasi sebelum mengeksekusi penghapusan.
  * Setelah berhasil, item langsung dihapus dari daftar tampilan tanpa perlu me-reload seluruh halaman dari awal.

### 3.7 Modul Kategori *(Opsional)*
* **Customer:** Daftar kategori (`GET /categories`) ditampilkan sebagai *filter chips* di halaman katalog, serta dukungan melihat detail kategori (`GET /categories/{id}`).
* **Admin:** Halaman khusus untuk menambah (`POST /categories`), mengubah (`PUT /categories/{id}` atau `POST` multipart dengan `_method=PUT` jika ganti gambar), dan menghapus (`DELETE /categories/{id}`). Catatan API: kategori yang masih memiliki produk tidak dapat dihapus oleh server, sehingga UI harus menampilkan pesan penolakan server dengan rapi.

---

## 4. Spesifikasi Pagination & Infinite Scroll

Berdasarkan pengujian langsung pada `GET /api/products?page=1` dan `GET /api/categories`, backend Mola Store sudah menerapkan *server-side pagination* dengan **10 item per halaman** (`per_page: 10`).

### 4.1 Aturan Fungsional Pagination
* **Parameter & Batas Data:** Request mengirim query `?page={n}` (mulai dari `page = 1`). Server mengembalikan **10 item per halaman** (angka genap, ideal untuk List maupun Grid 2 Kolom) beserta objek `pagination`:
  ```json
  "pagination": {
    "current_page": 1,
    "per_page": 10,
    "total": 25,
    "last_page": 3
  }
  ```
* **Pemicu Muat Otomatis (*Infinite Scroll*):** Ketika pengguna menggulir daftar hingga mendekati batas paling bawah (*pre-fetch threshold* sekitar 200px sebelum ujung bawah) dan `current_page < last_page`, aplikasi otomatis meminta `page = current_page + 1` dan menggabungkannya ke bawah daftar yang sudah ada.
* **Pull-to-Refresh:** Menggeser layar ke bawah dari posisi teratas akan me-reset halaman kembali ke `page = 1`, menyegarkan data terbaru, dan mengaktifkan kembali status muat lanjutan.
* **Reset pada Pencarian & Filter:** Setiap kali kata kunci pencarian, filter kategori, atau rentang harga (`min_price`/`max_price`) berubah, indeks halaman wajib di-reset ke `page = 1` agar data tidak tercampur.

### 4.2 Perilaku UI Berdasarkan State Pagination

| Kondisi | Tampilan UI yang Diharapkan |
| :--- | :--- |
| **Muat Awal (Halaman 1)** | Menampilkan animasi **Lottie Loading** di tengah layar. |
| **Muat Lanjutan (Halaman 2, 3, dst.)** | Daftar produk yang sudah tampil **tidak boleh hilang**; munculkan indikator loading kecil di bagian paling bawah daftar. |
| **Data Habis (`current_page >= last_page`)** | Hentikan permintaan ke API; tampilkan teks penutup halus di bagian bawah (contoh: *"Semua produk telah ditampilkan"*). |
| **Gagal saat Muat Lanjutan** | Pertahankan data yang sudah berhasil dimuat; tampilkan pesan singkat dan tombol **"Coba Lagi"** di bagian bawah daftar. |

### 4.3 Mitigasi Teknis Pagination
* **Pencegahan Duplicate Request:** Sistem wajib menolak pemicuan muat lanjutan apabila proses *fetch* halaman berikutnya masih berjalan atau `current_page >= last_page`.
* **Sinkronisasi CRUD Admin:** Saat Admin menghapus atau mengedit produk di halaman ke-2 atau ke-3, perubahan langsung diterapkan pada *state* lokal agar posisi guliran layar Admin tidak melompat kembali ke paling atas.

---

## 5. Pemetaan Resmi Endpoint REST API Mola Store

* **Base URL:** `https://mola.forloop.my.id/api`
* **Header Wajib Umum:**
  * `Accept: application/json`
  * `api-key: moL@-2026`
* **Header Tambahan:**
  * `Content-Type: application/json` (untuk body JSON; jangan dipasang saat mengirim `multipart/form-data`)
  * `Authorization: Bearer {token}` (untuk endpoint privat / admin)
* **Postman Collection:** [Google Drive Postman Collection](https://drive.google.com/drive/folders/1sIE_BO0ldy-A4kEH2s53klykI2LRls3y?usp=sharing)

### 5.1 Tabel Endpoint Utama (Wajib & Opsional Kategori)

| Modul | Fitur | Method | Path | Header Auth | Format / Query |
| :--- | :--- | :---: | :--- | :--- | :--- |
| Auth | Register | `POST` | `/register` | `api-key` | JSON: `name`, `email`, `phone`, `password`, `password_confirmation` |
| Auth | Login | `POST` | `/login` | `api-key` | JSON: `email`, `password` |
| Auth | Logout | `POST` | `/logout` | `api-key` + Token | Body kosong |
| Profile | Ambil Profil | `GET` | `/profile` | `api-key` + Token | - |
| Profile | Ubah Profil | `PUT` | `/profile` | `api-key` + Token | JSON parsial (`name`, `phone`, `full_name`, `gender`, `birth_date`, `address`, `city`, `province`, `postal_code`) |
| Profile | Upload Avatar | `POST` | `/profile/avatar` | `api-key` + Token | `multipart/form-data` field `avatar` (JPG/JPEG/PNG/WEBP, maks 2 MB) |
| Profile | Hapus Avatar | `DELETE` | `/profile/avatar` | `api-key` + Token | - |
| Product | List Produk | `GET` | `/products` | `api-key` | Query: `search`, `category_id`, `min_price`, `max_price`, `page` |
| Product | Detail Produk | `GET` | `/products/{id}` | `api-key` | - |
| Product | Search Produk | `GET` | `/products/search` | `api-key` | Query: `keyword` (min 2 karakter) |
| Product | Produk per Kategori | `GET` | `/products/category/{categoryId}` | `api-key` | - |
| Product | Tambah Produk | `POST` | `/products` | `api-key` + Admin Token | JSON (`category_id`, `name`, `slug`, `sku`, `description`, `price`, `stock`, `weight`, `is_active`) atau `multipart/form-data` (field `image`) |
| Product | Ubah Produk | `PUT` / `POST` | `/products/{id}` | `api-key` + Admin Token | JSON parsial (`PUT`), atau `POST` multipart dengan `_method=PUT` saat mengganti `image` |
| Product | Hapus Produk | `DELETE` | `/products/{id}` | `api-key` + Admin Token | - |
| Category *(Ops)* | List & Detail Kategori | `GET` | `/categories`, `/categories/{id}` | `api-key` | Query `?page=` pada list |
| Category *(Ops)* | Tambah Kategori | `POST` | `/categories` | `api-key` + Admin Token | JSON (`name`, `slug`, `description`, `is_active`) atau multipart field `image` |
| Category *(Ops)* | Ubah Kategori | `PUT` / `POST` | `/categories/{id}` | `api-key` + Admin Token | JSON (`PUT`), atau `POST` multipart dengan `_method=PUT` saat mengganti `image` |
| Category *(Ops)* | Hapus Kategori | `DELETE` | `/categories/{id}` | `api-key` + Admin Token | Gagal jika masih ada produk di kategori tersebut |

### 5.2 Endpoint Ekstra Tersedia *(Opsional Pengembangan Lanjut)*

| Modul | Daftar Endpoint | Header Auth | Catatan |
| :--- | :--- | :--- | :--- |
| **Cart** | `GET /cart`, `POST /cart/items` (`product_id`, `quantity`), `PUT /cart/items/{id}` (`quantity`), `DELETE /cart/items/{id}`, `DELETE /cart` | `api-key` + Token | `{id}` adalah ID `cart_items`, bukan ID produk |
| **Histories** | `GET /histories` (`?activity=&date_from=&date_to=&page=`), `GET /histories/{id}` | `api-key` + Token | Riwayat aktivitas pengguna |
| **Notifications** | `GET /notifications` (`?is_read=0\|1&page=`), `GET /notifications/{id}`, `PUT /notifications/{id}/read`, `PUT /notifications/read-all`, `DELETE /notifications/{id}`, `DELETE /notifications` | `api-key` + Token | Daftar & status baca notifikasi pengguna |

### 5.3 Contoh Struktur Response JSON

* **`POST /register` (200/201):**
  ```json
  {
    "success": true,
    "message": "Registrasi berhasil.",
    "data": {
      "user": { "id": 14, "name": "Budi Santoso", "email": "budi@example.com", "role": "customer" }
    }
  }
  ```
* **`POST /login` (200):**
  ```json
  {
    "success": true,
    "message": "Login berhasil.",
    "data": {
      "user": { "id": 14, "name": "Budi Santoso", "email": "budi@example.com" },
      "token": "14|xxxxxxxx",
      "token_type": "Bearer"
    }
  }
  ```
* **`GET /profile` (200):**
  ```json
  {
    "success": true,
    "message": "Profil berhasil diambil.",
    "data": {
      "user": { "id": 14, "name": "Budi Santoso", "email": "budi@example.com", "phone": "081234567890", "role": "customer" },
      "profile": {
        "full_name": "Budi Santoso",
        "gender": "male",
        "birth_date": "1998-05-20",
        "avatar": null,
        "address": "Jl. Sudirman No. 10",
        "city": "Bandar Lampung",
        "province": "Lampung",
        "postal_code": "35111"
      }
    }
  }
  ```
* **`GET /products?page=1` (Live Response):**
  ```json
  {
    "success": true,
    "message": "Daftar produk berhasil diambil.",
    "data": [
      {
        "id": 1,
        "category": { "id": 1, "name": "Elektronik", "slug": "elektronik" },
        "name": "Laptop Asus Vivobook 14",
        "slug": "laptop-asus-vivobook-14",
        "sku": "SKU-0001",
        "description": "Produk Laptop Asus Vivobook 14 berkualitas untuk kebutuhan sehari-hari.",
        "price": "7500000.00",
        "stock": 12,
        "weight": "1450.00",
        "image": "products/laptop-asus-vivobook-14.svg",
        "image_url": "https://mola.forloop.my.id/storage/products/laptop-asus-vivobook-14.svg",
        "is_active": true,
        "created_at": "2026-11-23T16:11:39.000000Z",
        "updated_at": "2026-11-23T16:11:39.000000Z"
      }
    ],
    "pagination": { "current_page": 1, "per_page": 10, "total": 25, "last_page": 3 }
  }
  ```

---

## 6. Arsitektur Teknis & Modular Design System

### 6.1 Arsitektur MVVM + Repository + Service
Aplikasi menerapkan alur data searah yang jelas:
`Pengguna -> View -> ViewModel -> Repository -> Service -> REST API`

* **Model (`data/models`):** Representasi struktur data JSON (`User`, `Profile`, `Product`, `Category`, `Pagination`) beserta konversi `fromJson` / `toJson` yang aman terhadap nilai `null` maupun angka bertipe string (`price`, `weight`).
* **Service (`data/services`):** Lapisan terendah yang memanggil `DioClient` untuk mengirim HTTP request ke Mola Store REST API dan mengembalikan model atau melempar exception terstruktur.
* **Repository (`data/repositories`):** Mengorkestrasi panggilan `Service` dan penyimpanan sesi lokal (`LocalStorageService` / `shared_preferences`).
* **ViewModel (`viewmodels`):** Mengelola logika bisnis, *pagination state*, dan status UI (`initial`, `loading`, `success`, `empty`, `error`). ViewModel tidak boleh bergantung pada widget UI.
* **View (`views`):** Murni menangani tampilan antarmuka dan interaksi pengguna. View dilarang melakukan HTTP Request atau mengakses `shared_preferences` secara langsung.

### 6.2 Struktur Direktori Proyek
```text
lib/
├── main.dart
├── core/
│   ├── constants/          # Base URL, api-key, Endpoint, Storage Keys, Asset Paths
│   ├── network/            # DioClient & AuthInterceptor (auto api-key + Bearer Token + handler 401)
│   ├── services/           # Wrapper SharedPreferences
│   ├── theme/              # Modular Design System (Colors, Typography, Spacing, Radius, Theme)
│   └── widgets/            # Komponen UI Reusable (Button, TextField, LogoMark, LottieStateView)
├── data/
│   ├── models/             # Model JSON (User, Profile, Product, Category, Pagination)
│   ├── services/           # Pemanggil HTTP Request per modul (Auth, Profile, Product, Category)
│   └── repositories/       # Abstraksi alur data & sesi per modul
├── viewmodels/             # Business Logic & State Management per modul
└── views/                  # Halaman UI (Splash, Auth, Profile, User, Admin)
```

### 6.3 Modular Design System
Seluruh gaya visual dipusatkan di folder `core/theme/` untuk menjamin konsistensi dan melarang penggunaan angka/warna *hardcode* di dalam View:
* **Warna (`app_colors`):** Menggunakan palet biru-putih Light Mode dengan penamaan semantik (`primary`, `primaryDark`, `primarySoft`, `accent`, `background`, `surface`, `border`, `borderSubtle`, `textPrimary`, `textSecondary`, `textOnPrimary`, `success`, `warning`, `error`).
* **Tipografi (`app_typography`):** Skala teks terstandar (`heading1`, `heading2`, `subtitle`, `body`, `bodyMedium`, `caption`, `button`) terpusat.
* **Ukuran & Spasi (`app_spacing` & `app_radius`):** Menggunakan sistem skala kelipatan 4px (`xxs`, `xs`, `sm`, `md`, `lg`, `xl`, `xxl`) untuk padding, margin, jarak antar elemen, dan kelengkungan sudut (*border radius*).

### 6.4 Panduan Penggunaan Animasi LottieFiles
Seluruh aset animasi JSON dari **LottieFiles** disimpan secara lokal di folder `assets/lottie/` agar tidak bergantung pada koneksi internet dan menjaga ukuran file tetap ringan (< 100 KB per file):
1. **Splash Screen (`splash_loader.json`):** Animasi pembuka aplikasi.
2. **Loading State (`loading.json`):** Indikator saat memuat data awal atau mengirim form.
3. **Empty State (`empty.json`):** Ditampilkan saat katalog kosong atau pencarian tidak menemukan hasil.
4. **Error / Offline State (`error_offline.json`):** Ditampilkan saat koneksi terputus atau server gagal merespons.
5. **Success Feedback (`success.json`):** Animasi singkat (sekali putar / non-loop) saat Register atau CRUD produk berhasil.

### 6.5 Rekomendasi Package Pendukung
* **State Management:** `provider` (ringan dan selaras dengan `ChangeNotifier` / ViewModel).
* **Networking:** `dio` (mendukung *Interceptor* otomatis untuk header `api-key`, `Bearer Token`, dan penanganan `401`).
* **Local Storage:** `shared_preferences` (wajib sesuai ketentuan tugas).
* **Animasi:** `lottie` (wajib sesuai ketentuan tugas).
* **Gambar SVG:** `flutter_svg` (dibutuhkan untuk merender `image_url` produk dan kategori bawaan server yang berformat `.svg`).
* **Media:** `image_picker` (untuk memilih foto avatar/produk dari galeri atau kamera).

---

## 7. Kebutuhan Non-Fungsional

1. **Keamanan Sesi & Header API:** Interceptor wajib menyisipkan `api-key: moL@-2026` di seluruh request dan `Authorization: Bearer {token}` pada endpoint privat. Penyembunyian menu Admin di UI hanya perlindungan tampilan; jika server mengembalikan `403 Forbidden`, aplikasi wajib menanganinya secara halus tanpa *crash*.
2. **Ketahanan Parsing Data:** Seluruh konversi JSON harus menerapkan *null-safety* dan konversi aman (termasuk field numerik berbentuk string seperti `price` dan `weight`, serta `profile` yang bisa memiliki field bernilai `null`).
3. **Responsivitas:** Tata letak harus adaptif untuk berbagai ukuran layar ponsel (menggunakan *scrollable container*, `Expanded`/`Flexible`/`Wrap`, dan menghindari dimensi piksel tetap yang berisiko *overflow*).

---

## 8. Saran Pembagian Tugas Kelompok

Agar pengerjaan proyek lebih cepat dan minim konflik kode (*merge conflict*), tugas dapat dibagi sebagai berikut:

| Peran Tim | Fokus Tanggung Jawab |
| :--- | :--- |
| **Anggota 1 (Core, Splash & Register)** | Setup folder MVVM, Modular Design System (`core/theme`), komponen reusable (`core/widgets`), integrasi `DioClient` + Interceptor (`api-key` & Bearer Token), `LocalStorageService`, Smart Splash Screen (`GET /profile`), dan Register (`POST /register` termasuk field `phone`). |
| **Anggota 2 (Login, Profile & Logout)** | Halaman Login (`POST /login` + cek `GET /profile` untuk membaca role), Halaman Profile (`GET`, `PUT /profile`), Upload & Hapus Avatar (`POST`/`DELETE /profile/avatar`), dan fitur Logout (`POST /logout`). |
| **Anggota 3 (User Catalog)** | Halaman Home Customer, daftar produk dengan **Pagination & Infinite Scroll** (`GET /products?page=`), Search dengan *debounce* (`GET /products/search?keyword=`), filter kategori (`GET /categories`), Detail Produk (`GET /products/{id}`), dan rendering gambar `.svg` + raster. |
| **Anggota 4 (Admin CRUD)** | Admin Dashboard, Form Tambah & Edit Produk (`POST /products`, `PUT /products/{id}`, dan `POST` multipart `_method=PUT` untuk gambar), Hapus Produk (`DELETE /products/{id}`), sinkronisasi state lokal, dan (opsional) CRUD Kategori. |

---

## 9. Acceptance Criteria (Kriteria Selesai / Siap Demo)

Proyek dinyatakan selesai dan siap dipresentasikan apabila seluruh poin berikut terpenuhi:
- [ ] Seluruh request API menyertakan `Accept: application/json` dan `api-key: moL@-2026`.
- [ ] Pengguna dapat melakukan Register (dengan `phone`), Login (beserta pengecekan role via `/profile`), dan Logout tanpa error.
- [ ] Token tersimpan di `shared_preferences`; saat aplikasi ditutup paksa dan dibuka kembali, Splash Screen otomatis mengarahkan pengguna ke halaman sesuai role (`admin` atau `customer`) tanpa login ulang.
- [ ] Jika token dihapus atau tidak valid (`401`), pengguna otomatis diarahkan kembali ke halaman Login.
- [ ] Profil dapat dilihat, diubah (`PUT /profile`), dan foto avatar berhasil diunggah maupun dihapus.
- [ ] Akun `customer` hanya melihat katalog produk (tidak ada tombol Tambah/Edit/Hapus).
- [ ] Akun `admin` dapat menambah, mengubah (teks maupun gambar), dan menghapus produk, serta perubahan langsung tercermin di daftar produk.
- [ ] Daftar produk memuat 10 item per halaman dan otomatis memuat data berikutnya saat digulir ke bawah (*infinite scroll*) hingga `current_page >= last_page`.
- [ ] Gambar produk `.svg` maupun raster tampil dengan rapi tanpa error.
- [ ] Seluruh animasi state (Splash, Loading, Empty, Error, Success) menggunakan LottieFiles lokal.
- [ ] Tidak ada warna, ukuran teks, atau spasi yang di-*hardcode* di dalam file View; seluruhnya mengacu pada Modular Design System.
- [ ] Struktur proyek mengikuti pola `View -> ViewModel -> Repository -> Service -> REST API`.

---

## 10. Status Konfirmasi Kontrak API & Catatan Lapangan

Hasil konfirmasi terhadap dokumentasi resmi `https://mola.forloop.my.id/` dan pengecekan endpoint live:
- [x] **Endpoint `DELETE` Produk:** Tersedia (`DELETE /api/products/{id}` dengan Admin Token).
- [x] **Akses Awal Public:** Endpoint `GET /products` dan `GET /categories` bersifat publik dengan `api-key`, sedangkan alur pembuka aplikasi tetap diarahkan melalui Smart Splash Screen -> Login agar pemisahan role `customer` dan `admin` langsung berjalan (dapat dibuka opsional sebagai mode jelajah publik jika diinginkan).
- [x] **Format Gambar Produk (Admin):** Mendukung `multipart/form-data` dengan field `image` pada `POST /products`, dan `POST /products/{id}` dengan `_method=PUT` untuk pembaruan gambar. Gambar bawaan server berformat `.svg`.
- [x] **Struktur Response Login, Role & Pagination:**
  * Token login berada di `data.token` (`token_type: "Bearer"`), sementara `role` (`"customer"` / `"admin"`) diambil dari `GET /profile` pada `data.user.role`.
  * Pagination menggunakan query `?page={n}` dan mengembalikan `pagination: { current_page, per_page: 10, total, last_page }`.

**Sisa hal kecil yang perlu disiapkan tim sebelum pengujian CRUD penuh:**
1. Kredensial akun **Admin** (email & password dari dosen atau seeder backend) untuk menguji alur dashboard dan CRUD produk/kategori Admin.
2. Uji coba cepat via Postman Collection untuk mencatat format detail pesan validasi `422` (misal aturan unik `phone`, `slug`, dan `sku`).
