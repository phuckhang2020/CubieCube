# Giải Rubik – app iOS (cài bằng eSign)

App giải khối Rubik 3x3 bằng thuật toán hai pha Kociemba, thường cho lời giải khoảng 20 nước. Hỗ trợ iOS 15 trở lên.

**Tính năng**
- Nhập màu trên lưới 6 mặt; mỗi màu có bộ đếm x/9 và báo lỗi bằng tiếng Việt khi nhập sai (sai số ô, góc xoay sai, cạnh bị lật…).
- Tạo khối xáo trộn ngẫu nhiên, hoặc nhập công thức xáo trộn (VD: `R U R' U'`).
- Khối 3D xoay theo từng bước: tới, lui, tự chạy, chỉnh tốc độ, chạm vào một nước để nhảy tới bước đó. Kéo trên khối để xoay góc nhìn.

## Build file .ipa (không cần máy Mac)

1. Tạo tài khoản tại https://github.com (miễn phí).
2. Bấm **New repository**, đặt tên `CubeSolver`, chọn **Public** (Actions miễn phí không giới hạn), rồi bấm **Create repository**.
3. Trong repo mới, bấm **uploading an existing file**. Giải nén file zip mình gửi, rồi **kéo toàn bộ nội dung bên trong thư mục `CubeSolver`** (gồm các thư mục `.github` và `CubeSolver`, cùng các file `project.yml`, `README.md`…) vào trang upload. Bấm **Commit changes**.
   > Lưu ý: phải có thư mục `.github/workflows/build-ipa.yml`. Nếu khi kéo thả mà thư mục `.github` không được tải lên, hãy bấm **Add file → Create new file**, gõ tên `.github/workflows/build-ipa.yml`, rồi dán nội dung file đó vào.
4. Mở tab **Actions**. Workflow **Build IPA (unsigned)** sẽ tự chạy, mất khoảng 3–6 phút. Nếu nó không tự chạy, chọn workflow đó và bấm **Run workflow**.
5. Khi build xong (dấu ✓ xanh), mở lượt chạy đó, kéo xuống mục **Artifacts** và tải **CubeSolver-ipa**. File tải về là một file zip; giải nén ra sẽ được `CubeSolver.ipa`.

Nếu build lỗi (dấu ✗ đỏ): mở lượt chạy, bấm vào bước bị đỏ và chép phần dòng có chữ `error:` gửi cho Claude để sửa.

## Ký và cài bằng eSign

1. Chuyển `CubeSolver.ipa` sang iPhone, qua iCloud Drive, Telegram, hoặc AirDrop từ máy khác. Mở file và chọn **Chia sẻ → eSign**, hoặc nhập file trong mục **Tệp tin** của eSign.
2. Trong eSign, chọn file .ipa và bấm **Ký**. Chọn chứng chỉ của bạn (.p12 + .mobileprovision). Nếu chứng chỉ không dùng mã định danh dạng wildcard (`*`), hãy đổi **Bundle ID** cho khớp với chứng chỉ.
3. Ký xong thì bấm **Cài đặt**.
4. Nếu iOS báo "Nhà phát triển không được tin cậy", vào **Cài đặt → Cài đặt chung → Quản lý VPN & Thiết bị** và bấm tin cậy chứng chỉ đó.
5. Trên iOS 16 trở lên, có thể phải bật **Chế độ nhà phát triển** (Developer Mode) trong **Cài đặt → Quyền riêng tư & Bảo mật**.

## Cách dùng

- Cầm khối với **tâm Trắng ở trên** và **tâm Xanh lá hướng về bạn**. Bấm nút **?** trong app để xem cách nhìn từng mặt.
- Bảng màu: Trên = Trắng, Dưới = Vàng, Trước = Xanh lá, Sau = Xanh dương, Phải = Đỏ, Trái = Cam.
- Khi làm theo lời giải, giữ nguyên hướng cầm khối như lúc nhập màu.

## Cấu trúc mã nguồn

```
CubeSolver/
  App/CubeSolverApp.swift        Điểm khởi động app
  Solver/CubieCube.swift         Mô hình khối và toạ độ
  Solver/TwoPhaseSolver.swift    Thuật toán Kociemba hai pha
  Solver/CubeState.swift         Chuyển đổi màu ⇄ mô hình, kiểm tra lỗi, ký hiệu nước đi
  Views/InputView.swift          Màn hình nhập màu
  Views/SolutionView.swift       Màn hình lời giải
  Views/CubeScene.swift          Khối 3D (SceneKit)
project.yml                      Cấu hình project (XcodeGen)
.github/workflows/build-ipa.yml  Workflow build trên GitHub Actions
```

Bộ giải được port từ [cubejs](https://github.com/ldez/cubejs) (giấy phép MIT); xem `THIRD_PARTY_NOTICES.md`.
