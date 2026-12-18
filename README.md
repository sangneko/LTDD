# 🎮 Thử Thách Biểu Cảm AR (AR Expression Challenge)

[![Website Thuyết Trình](https://img.shields.io/badge/%F0%9F%8C%90_XEM_WEB_GI%E1%BB%9AI_THI%E1%BB%86U_%26_DEMO_AR_60FPS-00E5FF?style=for-the-badge&logoColor=000000)](https://sangneko.github.io/LTDD/)
[![Nhánh Web gh-pages](https://img.shields.io/badge/Branch-gh--pages_(Source_Web)-9C64FF?style=for-the-badge&logo=github)](https://github.com/sangneko/LTDD/tree/gh-pages)
[![Flutter](https://img.shields.io/badge/Flutter-3.14+-02569B?style=for-the-badge&logo=flutter&logoColor=white)](https://flutter.dev)
[![Google ML Kit](https://img.shields.io/badge/Google_ML_Kit-On--Device_AI-FFC400?style=for-the-badge&logo=google&logoColor=black)](https://developers.google.com/ml-kit/vision/face-detection)

> **Đồ án Môn học: Lập Trình Di Động — Nhóm 6**
> Ứng dụng trò chơi tương tác điều khiển **100% bằng biểu cảm khuôn mặt thời gian thực** trên nền tảng Android, xây dựng bằng **Flutter**, **Android CameraX** và trí tuệ nhân tạo **Google ML Kit Face Detection** xử lý trực tiếp trên thiết bị (*On-device AI* — không cần kết nối Internet, độ trễ cực thấp, hiển thị đồ họa Filter AR mượt **60 FPS**).

---

## 🌐 Website Giới thiệu & Thuyết trình Đồ án Trực tuyến

Dự án đi kèm một **Landing Page thuyết trình & mô phỏng trực tiếp 5 Filter AR + 7 Biểu cảm ở 60 FPS** ngay trên trình duyệt (được đặt tại nhánh [`gh-pages`](https://github.com/sangneko/LTDD/tree/gh-pages)):

- 👉 **Truy cập Website Online:** **[https://sangneko.github.io/LTDD/](https://sangneko.github.io/LTDD/)**
- 🌿 **Mã nguồn Website (Nhánh `gh-pages`):** **[https://github.com/sangneko/LTDD/tree/gh-pages](https://github.com/sangneko/LTDD/tree/gh-pages)**

---

## 👥 Thành viên thực hiện — Nhóm 6

| STT | Mã số sinh viên | Họ và tên | Nhóm |
| :---: | :---: | :--- | :---: |
| 1 | `2380600235` | **Trần Minh Chiến** | 6 |
| 2 | `2380600368` | **Nguyễn Tuấn Bảo Duy** | 6 |
| 3 | `2380601900` | **Nguyễn Thái Sang** | 6 |

---

## 📑 Mục lục

1. [Giới thiệu & Tính năng chi tiết](#-1-giới-thiệu--tính-năng-chi-tiết)
2. [Chuẩn bị môi trường từ con số 0 (Cho máy chưa cài gì)](#-2-chuẩn-bị-môi-trường-từ-con-số-0-cho-máy-chưa-cài-gì)
3. [Tải mã nguồn dự án về máy](#-3-tải-mã-nguồn-dự-án-về-máy)
4. [Mở và cấu hình dự án trong Android Studio (Từng cú click)](#-4-mở-và-cấu-hình-dự-án-trong-android-studio-từng-cú-click)
5. [Cấu hình thiết bị chạy (Điện thoại thật hoặc Máy ảo Webcam)](#-5-cấu-hình-thiết-bị-chạy-điện-thoại-thật-hoặc-máy-ảo-webcam)
6. [Chạy ứng dụng & Thao tác Hot Reload / Hot Restart](#-6-chạy-ứng-dụng--thao-tác-hot-reload--hot-restart)
7. [Hướng dẫn cách chơi & Sử dụng bảng Cài đặt (Settings)](#-7-hướng-dẫn-cách-chơi--sử-dụng-bảng-cài-đặt-settings)
8. [Xuất file `.apk` độc lập để cài trực tiếp lên mọi máy Android](#-8-xuất-file-apk-độc-lập-để-cài-trực-tiếp-lên-mọi-máy-android)
9. [Cấu trúc thư mục & Giải thích kiến trúc kỹ thuật](#-9-cấu-trúc-thư-mục--giải-thích-kiến-trúc-kỹ-thuật)
10. [Bảng tổng hợp Lỗi thường gặp & Cách sửa tận gốc](#-10-bảng-tổng-hợp-lỗi-thường-gặp--cách-sửa-tận-gốc)

---

## ✨ 1. Giới thiệu & Tính năng chi tiết

### 🎯 Cơ chế trò chơi
Thay vì chạm tay vào màn hình, người chơi nhìn vào **Camera trước** và thực hiện đúng các thử thách biểu cảm ngẫu nhiên xuất hiện trên màn hình trong thời gian đếm ngược:

| # | Thử thách hiển thị | Cách thực hiện để qua màn | Cơ chế AI nhận diện |
| :-: | :--- | :--- | :--- |
| 1 | **Cười thật tươi!** | Cười rộng rõ ràng trước camera | `smilingProbability > 0.56` *(Chế độ nhạy cao: `> 0.45`)* |
| 2 | **Giữ mặt lạnh / Nghiêm túc!** | Giữ mặt bình thường, không cười, đầu thẳng, mở đều 2 mắt | `smile < 0.24`, góc nghiêng đầu `≤ 10.5°`, hai mắt mở `> 0.35` |
| 3 | **Chớp mắt nhanh 1 cái!** | Nhắm đồng thời cả 2 mắt rồi mở lại ngay | Máy trạng thái đóng 2 mắt đối xứng `< 60%` nền rồi mở lại trong `< 950ms` (chớp 1 lần qua ngay) |
| 4 | **Nháy mắt trái!** | Nháy nhanh **hoặc** nhắm giữ mắt bên trái của bạn ~0.2 giây | Tự học độ mở mắt nền (`_eyeOpenBaseline`), cho phép mắt phải hơi nheo tự nhiên |
| 5 | **Nháy mắt phải!** | Nháy nhanh **hoặc** nhắm giữ mắt bên phải của bạn ~0.2 giây | Tương tự nháy mắt trái, ánh xạ chuẩn xác theo chiều soi gương thực tế |
| 6 | **Nghiêng đầu sang trái!** | Nghiêng đầu về phía vai trái của bạn một góc nhẹ (`> 11°`) | Kết hợp **65% Landmark 2D nối 2 mắt + 35% Pose 3D `headEulerAngleZ`** & tự bù lệch cầm máy |
| 7 | **Nghiêng đầu sang phải!** | Nghiêng đầu về phía vai phải của bạn một góc nhẹ (`> 11°`) | Tương tự nghiêng trái, hiển thị trực tiếp số độ nghiêng (ví dụ: `14°`) ở thanh trạng thái |

### 🕶️ 5 Chế độ Filter AR 60 FPS (Vẽ trực tiếp trên `Canvas`)
1. **Kính Cyber**: Kính râm viền neon bám chính xác vào tâm 2 mắt thật, xoay theo góc nghiêng đầu và **tròng kính co lại nháy theo đúng bên mắt bạn đang nháy**.
2. **Vương miện**: Vương miện hoàng gia đính ngọc đổi màu theo thử thách, lơ lửng phía trên trán với chuyển động nhịp thở mượt ở 60 FPS.
3. **Mèo Neon**: Đôi tai mèo hồng neon trên đỉnh đầu + chiếc mũi tam giác trên đỉnh mũi thật + **6 sợi ria mèo tự động xòe rộng ra khi bạn cười**.
4. **Khung AI**: 4 góc khóa mục tiêu Sci-Fi co giãn theo nhịp thở kèm cột đo `%` mức độ cười trực tiếp bên cạnh khuôn mặt.
5. **Tắt Filter**: Hiển thị luồng camera sạch 100% không lớp phủ.

---

## 💻 2. Chuẩn bị môi trường từ con số 0 (Cho máy chưa cài gì)

> *Nếu máy bạn đã cài sẵn **Flutter**, **Git** và **Android Studio** hoạt động bình thường, bạn có thể nhảy thẳng sang **[Mục 3](#-3-tải-mã-nguồn-dự-án-về-máy)**.*

### 2.1. Cài đặt Git (để tải code)
1. Tải Git cho Windows tại: https://git-scm.com/download/win
2. Mở file vừa tải, bấm **Next** liên tục tới **Install → Finish**.

### 2.2. Cài đặt Flutter SDK & Thêm vào biến môi trường `PATH`
1. Truy cập trang chủ Flutter: https://docs.flutter.dev/get-started/install/windows/mobile
2. Tải gói **Flutter SDK (`.zip`)** bản mới nhất (yêu cầu Dart SDK `>= 3.14.0`).
3. Giải nén file `.zip` ra một thư mục đường dẫn ngắn, **không có dấu tiếng Việt và không nằm trong `Program Files`** (ví dụ khuyên dùng: `C:\src\flutter` hoặc `F:\flutter\flutter`).
   - *Kiểm tra:* Bên trong thư mục đó phải có thư mục con `bin` chứa file `flutter.bat` (ví dụ: `C:\src\flutter\bin\flutter.bat`).
4. **Thêm Flutter vào `PATH` của Windows** (để gõ được lệnh `flutter` ở mọi nơi):
   - Bấm phím **Windows**, gõ `env` → chọn **Edit the system environment variables**.
   - Bấm nút **Environment Variables...** ở góc dưới.
   - Ở khung trên (*User variables*), bấm đúp vào dòng **`Path`**.
   - Bấm nút **New** → dán đường dẫn tới thư mục `bin` của Flutter (ví dụ: `C:\src\flutter\bin`).
   - Bấm **OK → OK → OK** để lưu lại.
   - *(Quan trọng)* Tắt toàn bộ cửa sổ PowerShell / CMD / Android Studio đang mở rồi mở lại để Windows nhận `PATH` mới.

### 2.3. Cài đặt Android Studio, Android SDK & Plugin Flutter
1. Tải và cài đặt **Android Studio** tại: https://developer.android.com/studio
2. Mở Android Studio lần đầu, làm theo trình hướng dẫn *Standard* để tải **Android SDK**.
3. **Cài đặt Command-line Tools** (tránh lỗi thiếu SDK khi build):
   - Ở màn hình chào mừng Android Studio, chọn **More Actions** (hoặc **File → Settings**) → **Languages & Frameworks → Android SDK**.
   - Chuyển sang tab **SDK Tools** ở giữa màn hình.
   - Tích chọn các ô:
     - ✅ **Android SDK Build-Tools**
     - ✅ **Android SDK Command-line Tools (latest)**
     - ✅ **Android Emulator**
     - ✅ **Android SDK Platform-Tools**
   - Bấm **Apply → OK** để tải về.
4. **Cài đặt Plugin Flutter & Dart cho Android Studio:**
   - Ở màn hình chào mừng (hoặc vào **File → Settings**), chọn mục **Plugins** ở cột bên trái.
   - Chọn tab **Marketplace**, gõ tìm kiếm **`Flutter`**.
   - Bấm **Install** ở plugin **Flutter** (Android Studio sẽ hỏi cài kèm plugin **Dart** → bấm **Yes / Accept**).
   - Bấm **Restart IDE** để khởi động lại Android Studio.
5. **Chấp nhận giấy phép Android Licenses:**
   - Mở **PowerShell** hoặc **CMD** trên Windows và chạy:
     ```powershell
     flutter doctor --android-licenses
     ```
   - Nhấn phím `y` rồi `Enter` liên tục cho tới khi báo *All SDK package licenses accepted*.

---

## 📥 3. Tải mã nguồn dự án về máy

### Cách 1: Dùng lệnh Git (Khuyên dùng)
Mở **PowerShell**, **CMD** hoặc **Git Bash** tại thư mục bạn muốn lưu đồ án (ví dụ `Desktop` hoặc `Documents`) và chạy:

```bash
git clone https://github.com/sangneko/LTDD.git
cd LTDD
```

### Cách 2: Tải file `.zip` trực tiếp trên trình duyệt (Không cần Git)
1. Truy cập https://github.com/sangneko/LTDD
2. Bấm nút màu xanh lá **`<> Code`** → chọn **`Download ZIP`**.
3. Giải nén file `LTDD-main.zip` ra máy tính.
   - ⚠️ **Cực kỳ lưu ý khi giải nén:** Hãy kiểm tra xem bên trong thư mục giải nén có bị lồng 2 lớp thư mục (`LTDD-main\LTDD-main`) hay không. **Thư mục gốc đúng của dự án là thư mục chứa trực tiếp file `pubspec.yaml` và thư mục `lib/`.**

---

## 🛠️ 4. Mở và cấu hình dự án trong Android Studio (Từng cú click)

1. Mở **Android Studio**.
2. Chọn **File → Open...** *(Tuyệt đối **KHÔNG** bấm New Project hay New Flutter Project)*.
3. Trong cửa sổ chọn thư mục:
   - Tìm và bấm chọn đúng thư mục **`LTDD`** (hoặc `LTDD-main` nếu tải ZIP — thư mục mà ngay bên trong nó có chứa `pubspec.yaml`, `lib`, `android`, `test`).
   - Bấm **OK** (nếu hiện bảng hỏi *Trust Project?*, chọn **Trust Project**).
4. **Trỏ đường dẫn Flutter SDK cho project:**
   - Vào menu **File → Settings...** (phím tắt `Ctrl + Alt + S`).
   - Ở cây thư mục bên trái, mở **Languages & Frameworks → Flutter**.
   - Tại ô **Flutter SDK path**, bấm biểu tượng thư mục 📁 và chọn tới thư mục gốc Flutter của bạn (ví dụ: `C:\src\flutter` hoặc `F:\flutter\flutter` — lưu ý chọn thư mục cha `flutter`, không chọn sâu vào `bin`).
   - Bấm **Apply → OK**.
5. **Tải các gói thư viện (`pub get`) & Tự động sinh cấu hình máy:**
   - Mở file `pubspec.yaml` ở cây thư mục bên trái, bạn sẽ thấy một thanh ngang ở mép trên trình soạn thảo → bấm vào chữ **`Pub get`**.
   - **HOẶC** bấm mở tab **`Terminal`** ở thanh công cụ dưới cùng của Android Studio (phím tắt `Alt + F12`) và gõ:
     ```powershell
     flutter pub get
     ```
   - Chờ vài giây đến khi màn hình hiện dòng chữ **`Got dependencies!`** (mã thoát `exit code 0`).
   - *Tác dụng:* Bước này tải thư viện `camera` và `google_mlkit_face_detection` về máy bạn, đồng thời **tự động tạo mới file `android/local.properties`** chứa đúng đường dẫn Android SDK và Flutter SDK của chính máy tính bạn.

---

## 📱 5. Cấu hình thiết bị chạy (Điện thoại thật hoặc Máy ảo Webcam)

Vì đây là game nhận diện khuôn mặt qua **Camera thời gian thực**, bạn có 2 lựa chọn để chạy:

### Lựa chọn A: Chạy trên Điện thoại Android thật (🔥 KHUYÊN DÙNG NHẤT)
Chạy trên điện thoại thật cho hình ảnh camera sắc nét, góc rộng tự nhiên và tốc độ khóa cứng **60 FPS** mượt nhất:

1. **Bật chế độ Nhà phát triển (Developer Options) trên điện thoại:**
   - **Samsung / Google Pixel / Motorola / Asus:** Vào *Cài đặt → Thông tin điện thoại → Thông tin phần mềm* → chạm liên tiếp **7 lần** vào dòng **Số hiệu bản tạo (Build number)**.
   - **Xiaomi / Redmi / POCO (MIUI / HyperOS):** Vào *Cài đặt → Giới thiệu điện thoại* → chạm **7 lần** vào dòng **Phiên bản MIUI / Phiên bản OS**.
   - **OPPO / Realme (ColorOS):** Vào *Cài đặt → Giới thiệu về thiết bị → Phiên bản* → chạm **7 lần** vào **Số bản dựng**.
   - **Vivo:** Vào *Cài đặt → Cài đặt khác → Giới thiệu về điện thoại* → chạm **7 lần** vào **Phiên bản phần mềm**.
2. **Bật Gỡ lỗi USB (USB Debugging):**
   - Quay ra *Cài đặt → Hệ thống (hoặc Cài đặt bổ sung) → Tùy chọn nhà phát triển (Developer options)*.
   - Gạt bật **Gỡ lỗi USB (USB Debugging)**.
   - *(Riêng máy Xiaomi/Redmi)*: Gạt bật thêm cả dòng **Cài đặt qua USB (Install via USB)** ngay bên dưới để cho phép Android Studio cài app vào máy.
3. **Kết nối cáp USB với máy tính:**
   - Dùng cáp USB có truyền dữ liệu cắm điện thoại vào PC.
   - Trên màn hình điện thoại sẽ bật bảng hỏi *"Cho phép gỡ lỗi USB? (Allow USB debugging?)"* → tích vào ô *Luôn cho phép từ máy tính này* → bấm **Cho phép (Allow / OK)**.
   - Nhìn lên thanh công cụ trên cùng của Android Studio, bạn sẽ thấy tên điện thoại của bạn xuất hiện ngay trong ô chọn thiết bị!

---

### Lựa chọn B: Chạy trên Máy ảo Android Emulator (Dùng Webcam Laptop/PC)
Nếu không có sẵn điện thoại Android, bạn có thể dùng máy ảo ngay trên máy tính:

1. Trong Android Studio, nhìn sang cạnh phải (hoặc vào **Tools → Device Manager**).
2. Nếu chưa có máy ảo, bấm dấu **`+` (Create Virtual Device)** → chọn mẫu máy bất kỳ (ví dụ *Pixel 7* hoặc *Small Phone*) → tải một bản Android System Image (ví dụ API 34 / 35 / 36) → tiến tới bước cấu hình cuối.
3. **BẮT BUỘC — Kết nối Webcam thật của Laptop vào Camera của máy ảo:**
   - Ở danh sách máy ảo trong **Device Manager**, bấm biểu tượng dấu `⋮` (hoặc cây bút ✏️ **Edit**) cạnh máy ảo của bạn.
   - Cuộn xuống bấm nút **Show Advanced Settings** (hoặc mục *Additional settings*).
   - Tìm tới phần **Camera**:
     - Đổi **Front Camera** từ `Emulated` sang **`Webcam0`**.
     - Đổi **Back Camera** từ `VirtualScene` sang **`Webcam0`**.
   - Bấm **Finish / Save**.
4. Nếu máy ảo đang mở sẵn từ trước khi đổi cài đặt Camera, hãy tắt hẳn máy ảo hoặc bấm dấu `⋮` → chọn **Cold Boot** để máy ảo nhận diện Webcam thật của bạn (lưu ý tắt Zoom / Meet / ứng dụng Camera của Windows để không bị chiếm quyền Webcam).

---

## ▶️ 6. Chạy ứng dụng & Thao tác Hot Reload / Hot Restart

1. Nhìn lên **thanh công cụ góc trên bên phải** của Android Studio:
   - **Ô chọn thiết bị**: Đảm bảo đang hiện tên Điện thoại thật hoặc Máy ảo đang bật của bạn.
   - **Ô cấu hình chạy (Run Configuration)**: Bấm xổ xuống và **CHỌN ĐÚNG `main.dart`** (dòng có biểu tượng cánh chim Flutter màu xanh).
     - ⚠️ *Cảnh báo:* **Không** chọn `do_an_android` hay `app` có biểu tượng con robot Android, vì đó chỉ là module Gradle con, chạy nhầm sẽ không nạp toàn bộ engine Dart!
2. Bấm nút **Run** (hình tam giác màu xanh lá **▶**) hoặc nhấn phím tắt **`Shift + F10`**.
3. **Đợi biên dịch lần đầu:**
   - Lần chạy đầu tiên Gradle sẽ tải các gói Android Native và biên dịch mất khoảng **1 – 3 phút**.
   - Trong cửa sổ *Run* ở dưới có thể xuất hiện một vài dòng chữ màu vàng/đỏ kiểu `Note: ... uses unchecked or unsafe operations` hoặc `warning: [options] source value 8 is obsolete` — **đây chỉ là thông báo bình thường của trình biên dịch Java, KHÔNG phải lỗi**, bạn cứ chờ thanh tiến trình góc dưới phải chạy xong là app tự mở lên màn hình!
4. **Cấp quyền Camera lần đầu mở app:**
   - Ngay khi app mở lên thiết bị, hệ điều hành Android sẽ hỏi *"Cho phép ứng dụng chụp ảnh và quay video?"* → bấm **Trong khi dùng ứng dụng (While using the app)**.
5. **Mẹo khi chỉnh sửa code:**
   - **Hot Reload (Biểu tượng tia sét ⚡ / `Ctrl + \`):** Cập nhật giao diện tức thì trong chưa đầy 1 giây.
   - **Hot Restart (Mũi tên xoay vòng xanh 🔄 / `Ctrl + Shift + \`):** Khởi động lại trạng thái game từ đầu khi bạn có sửa hàm `initState()` hoặc đổi cấu trúc biến State.

---

## 🕹️ 7. Hướng dẫn cách chơi & Sử dụng bảng Cài đặt (Settings)

1. **Trước khi chơi:** Ngay ở màn hình chờ, Camera và lớp **Filter AR** đã hoạt động trực tiếp để bạn căn chỉnh khuôn mặt vào giữa màn hình và xem thử trạng thái nhận diện ở thanh dưới cùng (`Trạng thái: ...`).
2. **Bắt đầu ván chơi:** Bấm nút **`▶ Bắt đầu chơi`**:
   - Thực hiện đúng biểu cảm hiển thị trên thẻ thử thách phía trên màn hình.
   - Thanh tiến trình ngang sẽ đầy lên mượt mà khi bạn giữ đúng biểu cảm (riêng *Chớp mắt nhanh* và *Nháy mắt nhanh* sẽ qua vòng ngay tức thì).
   - Làm đúng liên tiếp nhiều câu sẽ kích hoạt chuỗi **🔥 Combo (`🔥x2`, `🔥x3`...)** cộng thêm điểm thưởng từ `+10` lên tối đa `+30 điểm/câu`, kèm lóe viền xanh lá và rung nhẹ.
   - Nếu hết thời gian đếm ngược mà chưa làm xong: viền màn hình lóe đỏ, chuỗi Combo về 0 và trừ 1 tim (ở chế độ Cổ điển) hoặc tự nhảy sang câu mới (ở chế độ Đua 60 giây).
3. **Tùy biến trong bảng ⚙️ Cài đặt (góc trên bên phải):**
   - Bấm biểu tượng bánh răng **⚙️** bất kỳ lúc nào (kể cả đang chơi dở — **đồng hồ sẽ tự động tạm dừng** để bạn không bị mất tim!).
   - **Chọn Filter AR**: Chuyển đổi tức thì giữa *Kính Cyber*, *Vương miện*, *Mèo Neon*, *Khung AI*, hoặc *Tắt Filter* và ngắm trực tiếp trên camera.
   - **Chế độ chơi**: Đổi giữa *Cổ điển (Theo mạng)* và *Đua 60 giây* (áp dụng cho ván mới).
   - **Độ khó**: *Dễ (7s/câu, 5 tim)* • *Vừa (5s/câu, 3 tim)* • *Khó (3s/câu, 2 tim)*.
   - **Hiệu ứng soi gương Camera**: Bật/tắt lật ngang hình ảnh nếu đổi sang thiết bị có driver camera đặc biệt.
   - **Camera độ phân giải HD**: Tắt mặc định để tối ưu tuyệt đối băng thông & khóa cứng 60 FPS; có thể bật trên các máy điện thoại cấu hình khỏe để hình nét hơn.
   - **Tăng độ nhạy nhận diện**: Hãy gạt bật mục này nếu bạn đang chơi ở nơi **ánh sáng yếu / ngược sáng**.
   - **Hiển thị bộ đếm FPS** & **Rung phản hồi (Haptic)**: Tùy ý bật/tắt theo sở thích.

---

## 📦 8. Xuất file `.apk` độc lập để cài trực tiếp lên mọi máy Android

Khi đi thuyết trình / bảo vệ đồ án hoặc gửi game cho bạn bè chơi thử mà không cần mở Android Studio, bạn hãy xuất file cài đặt **Release APK** (bản Release được tối ưu mã máy AOT nên chạy nhanh và mượt hơn bản Debug rất nhiều):

1. Mở **Terminal** tại thư mục dự án `LTDD` và chạy:
   ```powershell
   flutter build apk --release
   ```
2. Đợi báo `Built build\app\outputs\flutter-apk\app-release.apk`.
3. Lấy file `.apk` tại đường dẫn:
   ```text
   build\app\outputs\flutter-apk\app-release.apk
   ```
4. Gửi file `app-release.apk` qua Zalo / Google Drive / Cáp USB sang điện thoại Android → chạm vào file để cài đặt và mở chơi ngay!

---

## 🏗️ 9. Cấu trúc thư mục & Giải thích kiến trúc kỹ thuật

```text
LTDD/
├── android/
│   ├── app/src/main/AndroidManifest.xml  # Khai báo quyền android.permission.CAMERA
│   ├── app/build.gradle.kts              # Cấu hình applicationId, SDK version của ứng dụng
│   └── settings.gradle.kts               # Nạp Flutter Gradle Plugin Loader
├── lib/
│   ├── main.dart                         # Điểm khởi chạy (Entry point), cấu hình MaterialApp & Theme Material 3
│   ├── expression_game_page.dart         # Trái tim ứng dụng: Camera Stream, ML Kit AI, VSync Ticker 60FPS & Luật chơi
│   ├── face_filter_painter.dart          # Lớp dữ liệu nội suy SmoothedFaceData & CustomPainter vẽ 5 Filter AR
│   └── game_settings.dart                # Model cấu hình bất biến GameSettings & giao diện bảng Live Settings
├── test/
│   └── widget_test.dart                  # Kiểm thử giao diện cơ bản (Flutter Widget Smoke Test)
├── analysis_options.yaml                 # Bộ quy tắc kiểm tra chất lượng code chuẩn flutter_lints
└── pubspec.yaml                          # Quản lý phiên bản SDK và các gói thư viện (camera, mlkit)
```

### 💡 Điểm nhấn Kỹ thuật (Dành cho phần Báo cáo / Vấn đáp Đồ án)
- **Kiến trúc Vòng lặp Kép (Dual-Loop 15Hz AI + 60FPS VSync Render)**:
  - Luồng CameraX xuất ảnh định dạng `NV21` (Zero-copy 1 plane) sang Google ML Kit xử lý nền ở nhịp độ điều tiết **~15 lần/giây (`65ms`)**, giúp luồng giao diện gốc của hệ điều hành Android (*Java Main Looper*) luôn thông thoáng, không bao giờ xảy ra lỗi nghẽn treo *Application Not Responding (ANR)*.
  - Độc lập hoàn toàn với AI, một vòng lặp **`Ticker`** đồng bộ tần số quét màn hình (**60 FPS**) liên tục nội suy mượt tọa độ khuôn mặt, mắt, mũi và góc nghiêng bằng hàm mũ độc lập khung hình $t = 1 - e^{-24 \cdot \Delta t}$.
- **Tối ưu 0 lần Rebuild thừa**:
  - Bọc `CameraPreview` và `CustomPaint` trong các lớp `RepaintBoundary` riêng biệt, truyền dữ liệu thẳng qua `ValueNotifier` vào tham số `repaint:` của `CustomPainter`. Nhờ đó khi kính AR di chuyển 60 lần/giây, cây Widget giao diện và `CameraPreview` **không phải rebuild lại bất kỳ lần nào**.
- **Thuật toán Tự thích nghi (Adaptive Baseline & Sensor Fusion)**:
  - Tự động học độ mở mắt bình thường (`_eyeOpenBaseline`) của từng người chơi để nhận diện chớp/nháy mắt chính xác cả trong phòng thiếu sáng.
  - Kết hợp góc nghiêng 2D từ đường nối hai mắt thật với góc 3D `headEulerAngleZ`, kèm bộ tự động bù góc lệch cầm điện thoại (`_neutralTiltBias ±3.5°`).

---

## ❓ 10. Bảng tổng hợp Lỗi thường gặp & Cách sửa tận gốc

| # | Lỗi / Hiện tượng gặp phải | Nguyên nhân | Cách khắc phục chi tiết |
| :-: | :--- | :--- | :--- |
| 1 | Gõ `flutter pub get` báo đỏ: **`The term 'flutter' is not recognized...`** | Chưa thêm thư mục `flutter\bin` vào biến môi trường `PATH` của Windows, hoặc vừa thêm xong nhưng chưa tắt mở lại Android Studio. | Làm theo **[Mục 2.2](#-2-chuẩn-bị-môi-trường-từ-con-số-0-cho-máy-chưa-cài-gì)** để thêm `<thư_mục_flutter>\bin` vào `Path`, sau đó **tắt hoàn toàn Android Studio rồi mở lại**. |
| 2 | Mở project lên chỉ thấy nút **`Add Configuration`** ở góc trên, không thấy `main.dart` | Bạn đã mở nhầm thư mục cha bên ngoài (khi giải nén bị lồng 2 cấp thư mục) hoặc chưa cài plugin **Flutter**. | Vào **File → Open...**, chọn đúng thư mục nào mà **ngay bên trong nó nhìn thấy trực tiếp file `pubspec.yaml`**. Đồng thời kiểm tra đã cài plugin Flutter ở mục *Plugins* chưa. |
| 3 | Lỗi Gradle Sync: **`Included build '...flutter_tools\gradle' does not exist`** hoặc **`Plugin directory does not exist`** | File `local.properties` hoặc cache plugin chưa được cập nhật theo đường dẫn máy mới. | Mở tab **Terminal** trong Android Studio chạy lệnh `flutter pub get`, sau đó bấm **File → Sync Project with Gradle Files** (hoặc nút *Try Again*). |
| 4 | Dòng `main.dart` có **dấu `x` màu đỏ** hoặc nút **Run (▶)** bị xám không bấm được | Chưa khai báo đường dẫn Flutter SDK trong cài đặt của Android Studio, hoặc chưa mở thiết bị/máy ảo nào. | Vào **File → Settings → Languages & Frameworks → Flutter**, điền đường dẫn thư mục Flutter SDK vào ô *Flutter SDK path* → **OK**, và bật ít nhất 1 máy ảo hoặc cắm điện thoại thật. |
| 5 | Bấm **Hot Reload (⚡)** hiện màn hình đỏ báo lỗi `is not a subtype of type...` | Vừa thay đổi kiểu dữ liệu của biến State hoặc hàm `initState()`, Hot Reload vẫn giữ biến cũ trong RAM. | Bấm nút **Stop (ô vuông đỏ ⏹)** trên thanh công cụ rồi bấm lại nút **Run (tam giác xanh ▶)** để nạp lại State sạch từ đầu. |
| 6 | Camera trên máy ảo chỉ hiện hình căn phòng hoạt hình 3D hoặc ô bàn cờ, không thấy mặt bạn | Máy ảo đang để cấu hình Camera mặc định là `Emulated` / `VirtualScene` thay vì Webcam thật, hoặc Webcam đang bị app khác (Zoom/Camera) chiếm dụng. | Tắt các app đang dùng Webcam trên Windows, chỉnh Camera máy ảo sang **`Webcam0`** theo **[Mục 5 - Lựa chọn B](#lựa-chọn-b-chạy-trên-máy-ảo-android-emulator-dùng-webcam-laptoppc)** rồi **Cold Boot** lại máy ảo. |
| 7 | Hình camera bị ngược trái/phải trên một dòng máy lạ | Driver HAL camera riêng của thiết bị đó tự lật gương khác chuẩn CameraX. | Bấm nút **⚙️ Cài đặt** góc trên phải trong game → gạt công tắc **Hiệu ứng soi gương Camera** là khớp đúng ngay lập tức! |
