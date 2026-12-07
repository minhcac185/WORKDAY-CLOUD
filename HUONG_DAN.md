# WORKDAY CLOUD — 2 điện thoại, 2 vai trò

## Thành phần
- `index.html`: website dùng trên điện thoại và máy tính.
- `supabase_setup.sql`: tạo database, quyền truy cập và kho ảnh riêng tư.

## A. Tạo backend Supabase
1. Truy cập https://supabase.com/ và tạo tài khoản/dự án mới.
2. Trong dự án, mở **SQL Editor → New query**.
3. Mở `supabase_setup.sql`, sao chép toàn bộ nội dung, dán vào SQL Editor và bấm **Run**.
4. Mở **Project Settings → API** (hoặc mục API Keys).
5. Sao chép **Project URL** và khóa **anon/public** hoặc **publishable**. TUYỆT ĐỐI không dùng `service_role`/secret key trên website.

## B. Đưa website lên mạng
1. Đưa file `index.html` lên một dịch vụ host trang tĩnh hỗ trợ HTTPS (ví dụ Netlify Drop hoặc Cloudflare Pages).
2. Mở đường dẫn website HTTPS vừa được cấp trên điện thoại của bạn và điện thoại nhân viên.
3. Nhập cùng Project URL và anon/public key ở màn hình thiết lập trên cả hai máy.

## C. Tạo tài khoản
1. Trên điện thoại admin: bấm **Tạo tài khoản**, nhập email và mật khẩu (tối thiểu 8 ký tự).
2. Xác nhận email nếu Supabase yêu cầu.
3. Làm tương tự trên điện thoại người chấm công bằng email/mật khẩu riêng.
4. Trong Supabase → **SQL Editor**, chạy lệnh sau, thay email bằng email admin thật:
   `update public.profiles set role='admin', display_name='Admin' where email='email-cua-ban@example.com';`
5. Người còn lại mặc định là `employee`. Đăng xuất rồi đăng nhập lại để tải quyền mới.

## D. Sử dụng
- Nhân viên: Chấm công → Bắt đầu làm / Kết thúc ca; gửi ảnh và ghi chú; mục Ăn uống để ghi nhận bữa ăn.
- Admin: đăng nhập tài khoản admin, xem toàn bộ lịch sử và ảnh của nhân viên, xem danh sách nhân viên, xuất CSV.
- Hai thiết bị phải có internet; dữ liệu được lưu trên Supabase và tải về khi đăng nhập.

## Bảo mật và giới hạn
- Mỗi người giữ tài khoản riêng; không chia sẻ mật khẩu.
- Chỉ dùng khóa anon/public trong website. Không bao giờ dán `service_role` key.
- Ảnh được lưu trong bucket private; website tạo link xem ảnh tạm thời.
- Đây là bản nền tảng tối giản: chưa có xác minh vị trí/GPS, nhận diện khuôn mặt, duyệt đơn nghỉ, phân ca, hay tính lương.
- Không lưu thông tin nhạy cảm không cần thiết. Hãy dùng mật khẩu riêng, mạnh và bật xác nhận email.
- Tài khoản admin phải được gán role bằng SQL như hướng dẫn; không có chức năng tự nâng quyền trong website.
