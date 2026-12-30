# Bóng Bay Toán — Nội dung điền vào App Store Connect (bản 1.0)

**Hướng phát hành (chốt 30/12/2026): chưa phát hành ở Việt Nam.** Trang chính là bản tiếng Anh:
điền tên, mô tả, từ khóa và ảnh theo [app_store_listing_en.md](app_store_listing_en.md) trước. File này dùng cho
các mục chung (1–4) và cho bản tiếng Việt thêm sau (không bắt buộc).

Copy từng mục vào App Store Connect. Chỗ `[...]` là chỗ bạn tự điền.

---

## 1. App Information (thông tin chung)

| Mục | Giá trị |
|---|---|
| Name (tối đa 30) | `Bóng Bay Toán` |
| Subtitle (tối đa 30) | `Bé luyện tính nhẩm lớp 1–5` |
| Bundle ID | `com.mathkids.balloonMath` |
| Primary Language | **English (U.S.)**; Vietnamese thêm sau cũng được |
| Primary Category | **Education** |
| Secondary Category | **Games → Educational** (Games → Family cũng được) |
| Content Rights | "This app does not contain, show, or access third-party content" (âm thanh do chính project tạo ra bằng `tool/generate_sounds.dart`) |
| Age Rating | Xem mục 4 |

## 2. Pricing and Availability

- Price: **Free**
- Availability: chọn **từng nước cụ thể**, không chọn "tất cả các nước"
  - Bỏ **Việt Nam**: chưa có giấy phép game
  - Bỏ **Trung Quốc**: cần số phê duyệt
  - Bỏ **Hàn Quốc**: có thể cần mã phân loại
  - Chọn các nước còn lại
- Nước mới Apple mở thêm sau này: không tự động bật
- **EU (Digital Services Act)**: phải tự khai có phải "trader" (người kinh doanh) hay không. Nếu có, địa chỉ, điện thoại và email sẽ hiện công khai trên trang app ở EU. Chưa muốn khai thì bỏ các nước EU ở lần đầu.
- Kiểm tra lại trước khi bấm gửi duyệt: Việt Nam **không** được chọn

## 3. App Privacy

- "Do you or your third-party partners collect data from this app?" → **No, we do not collect data from this app**
- Privacy Policy URL: `https://khanhcv1902.github.io/bongbaytoan/privacy.html`

## 4. Age Rating (bảng câu hỏi)

- Trả lời **None / No** cho mọi câu về bạo lực, nội dung người lớn, cờ bạc, thuốc lá/rượu, kinh dị, ngôn từ thô tục…
- Unrestricted web access: **No**
- User-generated content / chat / messaging: **No**
- Advertising: **No**
- In-app purchases: **No**
- **Made for Kids: Yes → nhóm tuổi 6–8**

Kết quả mong đợi: **4+**, có nhãn Kids 6–8.

## 5. Version 1.0 — Trang hiển thị trên store

**Support URL:** `https://khanhcv1902.github.io/bongbaytoan/`

**Marketing URL:** (để trống)

**Copyright:** `2026 [Tên của bạn]`

**Keywords** (94 byte, giới hạn 100; không cần lặp "bóng bay", "toán" vì đã có trong tên):

```
tính nhẩm,học toán,cộng trừ,nhân chia,lớp 1,lớp 2,lớp 3,bé học,giáo dục
```

**Promotional Text** (tối đa 170, sửa được bất cứ lúc nào không cần duyệt lại):

```
Chạm đúng quả bóng mang đáp án! Bé luyện cộng, trừ, nhân, chia qua 5 hòn đảo phiêu lưu đầy màu sắc. Miễn phí, không quảng cáo, chơi không cần mạng.
```

**Description** (tối đa 4000):

```
Bóng Bay Toán giúp bé luyện tính nhẩm theo cách vui nhất: phép tính hiện trên màn hình, những quả bóng bay mang các đáp án bay lên, và bé chạm thật nhanh vào quả bóng đúng!

PHIÊU LƯU 5 HÒN ĐẢO
Từ Đảo Kẹo Ngọt, Đảo Rừng Xanh, Đảo San Hô, Đảo Núi Lửa đến Đảo Mây Trời — mỗi đảo ứng với một lớp, từ Lớp 1 đến Lớp 5. Vượt qua từng màn, thu thập sao, hạ màn trùm cuối đảo để nhận vương miện và trở thành Vua Toán Học!

LUYỆN TẬP THEO Ý THÍCH
Bé (hoặc ba mẹ) chọn phép tính muốn luyện — Cộng, Trừ, Nhân, Chia hoặc Trộn — và độ khó Dễ, Vừa, Khó. Càng khó, bóng càng nhiều và bay càng nhanh.

VÌ SAO BA MẸ YÊN TÂM
• Miễn phí hoàn toàn
• Không quảng cáo, không mua hàng trong ứng dụng
• Không thu thập bất kỳ dữ liệu nào của bé
• Chơi được khi không có mạng
• Có thể tắt nhạc nền và âm thanh

Bóng Bay Toán phù hợp cho học sinh tiểu học muốn luyện phản xạ tính nhẩm mỗi ngày — chỉ vài phút mỗi lượt chơi.
```

**What's New** (bản 1.0 không cần).

## 6. App Review Information (gửi cho người duyệt của Apple — viết tiếng Anh)

- Sign-in required: **No**
- Contact: `[Họ tên]`, `[Số điện thoại có mã +84]`, `[Email]`
- Notes:

```
Bóng Bay Toán is a mental-math game for primary school children (grades 1–5). It follows the device language: Vietnamese, or English on all other devices.
How to play: a math problem is shown at the bottom; balloons carrying possible answers float up; tap the balloon with the correct answer.
- "Phiêu lưu" (Adventure): a map of 5 islands with levels for grades 1–5. Levels unlock in order.
- "Luyện tập" (Practice): choose an operation and a difficulty, then tap "CHƠI NGAY" (Play).
The app has no account, no ads, no in-app purchases, no third-party SDKs, no external links, and makes no network requests. Progress is stored locally on the device only.
```

## 7. Screenshots

Bắt buộc **iPhone 6.9"**: 1320 × 2868 px (hoặc bộ 6.5": 1284 × 2778 px). Cần 3–10 ảnh, ảnh dọc.

**Đã có sẵn 5 ảnh đúng kích thước** trong `store/screenshots/` — kéo thả vào App Store Connect theo đúng thứ tự tên file:

1. `1_choi_game.png` — đang chơi, bóng bay mang đáp án
2. `2_ket_qua_vuong_mien.png` — 3 sao, nhận vương miện, kỷ lục mới
3. `3_ban_do_5_dao.png` — bản đồ phiêu lưu, 3/5 vương miện
4. `4_trang_chu.png` — trang chủ: Phiêu lưu + Luyện tập
5. `5_ban_do_man_trum.png` — bản đồ trước màn trùm (dự phòng)

Ảnh được chụp tự động từ bản web của game (Chrome, khung 440 × 956 @3x) với tiến độ nạp sẵn. Phông chữ trên iPhone thật hơi khác một chút; khi đã có TestFlight có thể thay bằng ảnh chụp từ máy thật nếu muốn.

Muốn tự chụp thêm ngay trên Windows (không cần iPhone):
1. `flutter run -d chrome`
2. Trong Chrome bấm F12 → biểu tượng điện thoại (Toggle device toolbar) → **Dimensions: Edit… → Add custom device**: Width `440`, Height `956`, Device pixel ratio `3` → chọn thiết bị đó.
3. Chơi tới màn muốn chụp → bấm `Ctrl+Shift+P` → gõ **Capture screenshot** → được ảnh đúng 1320 × 2868.
