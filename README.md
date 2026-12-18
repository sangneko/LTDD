# 🎮 Thử Thách Biểu Cảm AR (AR Expression Challenge)

Đồ án Lập Trình Di Động — Ứng dụng trò chơi tương tác điều khiển hoàn toàn bằng **biểu cảm khuôn mặt thời gian thực** được xây dựng bằng **Flutter**, **Android CameraX** và trí tuệ nhân tạo **Google ML Kit Face Detection** chạy trực tiếp trên thiết bị (*On-device AI*, không cần Internet).

---

## 👥 Thành viên thực hiện — Nhóm 6

| STT | Mã số sinh viên | Họ và tên | Nhóm |
| :---: | :---: | :--- | :---: |
| 1 | `2380600235` | **Trần Minh Chiến** | 6 |
| 2 | `2380600368` | **Nguyễn Tuấn Bảo Duy** | 6 |
| 3 | `2380601900` | **Nguyễn Thái Sang** | 6 |

---

## ✨ Tính năng nổi bật

- **🪞 Camera Full màn hình & Hiệu ứng soi gương chuẩn**: Tự động đồng bộ chiều gương tự nhiên (nghiêng/quay sang trái → hình trên màn hình sang trái).
- **😎 7 Thử thách Biểu cảm thông minh**:
  1. `Cười thật tươi!`
  2. `Giữ mặt lạnh / Nghiêm túc!`
  3. `Chớp mắt nhanh 1 cái!`
  4. `Nháy mắt trái!` *(bắt được cả nháy nhanh lẫn nháy giữ, tự học độ mở mắt nền theo ánh sáng phòng)*
  5. `Nháy mắt phải!`
  6. `Nghiêng đầu sang trái!` *(kết hợp 2D Eye Landmarks + 3D Pose EulerZ & tự bù độ lệch cầm máy)*
  7. `Nghiêng đầu sang phải!`
- **✨ 5 Chế độ Filter AR mượt 60 FPS**:
  - **Kính Cyber**: Bám sát tâm 2 mắt thật, xoay theo đầu và tròng kính tự động nháy theo mắt bạn.
  - **Vương miện**: Lơ lửng trên trán với chuyển động nhịp thở mượt ở 60 FPS.
  - **Mèo Neon**: Tai mèo + mũi hồng + bộ ria mèo tự động xòe rộng ra khi bạn cười tươi.
  - **Khung AI**: 4 góc khóa mục tiêu kèm thanh đo `%` độ cười trực tiếp.
  - **Tắt Filter**: Giao diện camera thuần túy.
- **🔥 Gameplay & Bảng Cài đặt trực tiếp (Live Settings)**:
  - **2 Chế độ chơi**: *Cổ điển (Theo mạng sống)* và *Đua 60 giây (Time Attack)*.
  - **3 Mức độ khó**: *Dễ (7s / 5 tim)*, *Vừa (5s / 3 tim)*, *Khó (3s / 2 tim)*.
  - Chuỗi **🔥 Combo** nhân điểm thưởng, lưu **🏆 Kỷ lục**, phản hồi rung **Haptic**, lóe viền màn hình xanh/đỏ.
  - Mở **⚙️ Cài đặt** giữa trận tự động tạm dừng đồng hồ và cho xem trước Filter AR trực tiếp.

---

## 🛠️ Yêu cầu hệ thống

- **Flutter SDK**: `>= 3.14.0` ([Hướng dẫn cài đặt Flutter](https://docs.flutter.dev/get-started/install))
- **Android Studio** (đã cài đặt **Android SDK**, **Flutter plugin** và **Dart plugin**)
- **Thiết bị chạy**:
  - **Khuyên dùng**: Điện thoại Android thật cắm cáp USB (bật *USB Debugging*) để camera mượt và nét nhất.
  - **Thay thế**: Máy ảo Android Emulator có cấu hình Front/Back Camera là `Webcam0` (sử dụng webcam laptop).

---

## 🚀 Hướng dẫn tải và chạy chi tiết (A → Z)

### Bước 1: Clone dự án từ GitHub

Mở **Terminal / PowerShell / Git Bash** và chạy:

```bash
git clone https://github.com/sangneko/LTDD.git
cd LTDD
```

### Bước 2: Mở dự án trong Android Studio

1. Mở **Android Studio** → chọn **File → Open...**
2. Chọn đúng thư mục **`LTDD`** vừa clone về (thư mục chứa trực tiếp file `pubspec.yaml`) → bấm **OK**.
3. Kiểm tra đường dẫn Flutter SDK trong Android Studio:
   - Vào **File → Settings** *(hoặc Preferences trên macOS)* → **Languages & Frameworks → Flutter**.
   - Tại ô **Flutter SDK path**, trỏ đúng tới thư mục giải nén Flutter trên máy bạn (ví dụ: `C:\src\flutter`) → bấm **Apply → OK**.

### Bước 3: Tải thư viện (`flutter pub get`)

- Bấm nút **Pub get** trên thanh thông báo hiện ra khi mở file `pubspec.yaml`, **HOẶC** mở tab **Terminal** ở dưới cùng Android Studio và chạy:

```bash
flutter pub get
```

> **Lưu ý:** Lệnh `flutter pub get` sẽ tự động sinh mới file `android/local.properties` và cấu hình đường dẫn plugin theo đúng máy tính của bạn.

### Bước 4: Kết nối thiết bị & Chạy ứng dụng

- **Cách A — Chạy trên điện thoại Android thật (Khuyên dùng):**
  1. Trên điện thoại: vào **Cài đặt → Giới thiệu điện thoại** → chạm 7 lần vào *Số bản dựng (Build number)* để bật **Tùy chọn nhà phát triển (Developer options)**.
  2. Vào **Tùy chọn nhà phát triển** → bật **Gỡ lỗi USB (USB Debugging)**.
  3. Cắm cáp USB nối điện thoại với máy tính và bấm **Cho phép (Allow)** trên màn hình điện thoại.
- **Cách B — Chạy trên máy ảo (Android Emulator dùng Webcam laptop):**
  1. Mở **Device Manager** trong Android Studio → bấm biểu tượng chỉnh sửa (✏️) máy ảo → **Show Advanced Settings**.
  2. Tại mục **Camera**, chuyển **Front** (và **Back**) sang **`Webcam0`** → bấm **Finish** và khởi động máy ảo.

- Trên thanh công cụ trên cùng của Android Studio:
  1. Ô cấu hình chạy: chọn **`main.dart`** (có biểu tượng Flutter, **không** chọn `do_an_android`).
  2. Ô thiết bị: chọn tên điện thoại hoặc máy ảo của bạn.
  3. Bấm nút **Run (▶)** màu xanh lá (hoặc nhấn `Shift + F10`). Lần đầu mở app trên máy, hãy bấm **Cho phép (Allow)** quyền sử dụng Camera.

---

## 📦 Xuất file cài đặt `.apk` (Cài trực tiếp lên điện thoại)

Nếu muốn đóng gói thành file `.apk` độc lập để gửi cài lên bất kỳ máy Android nào (chạy chế độ Release siêu mượt):

```bash
flutter build apk --release
```

File `.apk` sau khi build xong sẽ nằm tại:
`build/app/outputs/flutter-apk/app-release.apk`

---

## 📂 Cấu trúc mã nguồn

```text
LTDD/
├── android/                        # Cấu hình Android Native & quyền CAMERA
├── lib/
│   ├── main.dart                   # Điểm khởi chạy ứng dụng & cấu hình Material 3
│   ├── expression_game_page.dart   # Luồng Camera, ML Kit AI (~15Hz), VSync Ticker 60 FPS & Luật chơi
│   ├── face_filter_painter.dart    # CustomPainter vẽ 5 lớp phủ Filter AR thời gian thực
│   └── game_settings.dart          # Model cài đặt & giao diện bảng Live Settings
├── test/
│   └── widget_test.dart            # Kiểm thử giao diện cơ bản (Smoke test)
└── pubspec.yaml                    # Khai báo dependencies (camera, google_mlkit_face_detection)
```

---

## ❓ Xử lý một số lỗi thường gặp

| Triệu chứng / Thông báo lỗi | Nguyên nhân & Cách khắc phục |
| :--- | :--- |
| `'flutter' is not recognized...` trong Terminal | Máy chưa thêm thư mục `flutter\bin` vào biến môi trường **PATH** của Windows. Hãy thêm `<đường_dẫn_flutter>\bin` vào *Environment Variables → Path* rồi khởi động lại Android Studio. |
| Nút **Run (▶)** bị mờ hoặc có dấu `x` đỏ ở `main.dart` | Chưa cấu hình đường dẫn Flutter SDK trong **File → Settings → Languages & Frameworks → Flutter** hoặc đang chọn nhầm cấu hình `do_an_android` thay vì `main.dart`. |
| Màn hình camera trên máy ảo hiện hình phòng ảo thay vì mặt thật | Tắt máy ảo, vào **Device Manager → Edit (✏️) → Show Advanced Settings → Camera** đổi **Front** thành `Webcam0`, sau đó Cold Boot lại máy ảo. |
| Khó bắt biểu cảm khi chơi trong phòng quá tối | Bấm nút **⚙️ Cài đặt** ở góc trên bên phải → bật công tắc **Tăng độ nhạy nhận diện**. |
