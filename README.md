# Restaurant Ordering Flutter

Ứng dụng Flutter đơn giản kết nối với backend `OrderingSystem`.

## Chức năng đã nối API

- Đăng nhập, lưu token và refresh token.
- Thu ngân/Admin/Manager: xem bàn, xem menu, tạo đơn mới hoặc thêm món vào đơn đang mở, rồi gửi xuống bếp.
- Kitchen: xem đơn theo Bếp/Bar, bắt đầu chuẩn bị và đánh dấu món hoặc cả đơn đã xong.
- Đăng xuất và tự xóa phiên tại máy.

Các file được chia nhỏ để dễ đọc:

- `lib/services/api_service.dart`: tất cả request HTTP và xử lý token.
- `lib/models/`: các object nhận từ JSON.
- `lib/screens/`: mỗi màn hình một file.

## Chạy ứng dụng

1. Chạy backend trong `OrderingSystem/OrderingSystem` trên cổng `5083`.
2. Trong thư mục này, chạy `flutter pub get`.
3. Chạy Android emulator rồi dùng `flutter run`.

Mặc định app gọi `http://10.0.2.2:5083`; đây là địa chỉ Android emulator dùng để truy cập máy chạy backend. Khi chạy trên điện thoại thật, thay bằng IP LAN của máy chạy .NET:

```bash
flutter run --dart-define=API_BASE_URL=http://192.168.1.10:5083
```

Tài khoản development có sẵn:

- `cashier@test.com` / `123456` để gọi món.
- `kitchen@test.com` / `123456` để vào màn bếp.
- `admin@test.com` / `123456` để gọi món với quyền Admin.

Flutter Web sẽ bị CORS chặn vì backend hiện chưa cấu hình CORS. Hãy dùng Android/iOS/desktop hoặc bổ sung CORS ở backend.
