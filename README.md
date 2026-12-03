# Nhịp — quản lý công việc nhóm nhỏ

Ứng dụng web tĩnh, không cần build step. Chạy thử cục bộ bằng cách mở `index.html`. Dữ liệu cục bộ được lưu trong `localStorage` của trình duyệt. Có thể kết nối Supabase để các thành viên dùng chung danh sách công việc.

## Chạy thử

1. Mở `index.html` trong trình duyệt hiện đại.
2. Chọn **Thêm công việc** để tạo việc, gán người, ưu tiên, trạng thái, hạn và chu kỳ lặp.
3. Dữ liệu mẫu chỉ nằm trên máy đang mở trang. Nút **Xuất** tải bản sao JSON.

## Dùng chung dữ liệu với Supabase

1. Tạo project Supabase miễn phí tại [supabase.com](https://supabase.com/).
2. Trong **SQL Editor**, mở và chạy nội dung `supabase/schema.sql`.
3. Trong **Project Settings → API**, lấy Project URL cùng anon/publishable key. Không bao giờ đưa `service_role` key vào trang web.
4. Mở ứng dụng, chọn **Cài đặt**, nhập URL, key và tên nhóm, sau đó **Lưu & kết nối**.
5. Nhập cùng URL/key vào từng thiết bị. Các thay đổi được đồng bộ qua Supabase và làm mới theo chu kỳ 20 giây.

**Quyền truy cập của bản khởi đầu:** SQL trên mở bảng công việc cho mọi khách truy cập có URL/key để nhóm có thể dùng ngay mà không cần đăng nhập. URL và publishable/anon key là thông tin công khai; bất cứ ai biết chúng đều có thể xem, sửa, hoặc xoá dữ liệu của bảng. Chỉ dùng dữ liệu công việc không nhạy cảm và chỉ chia sẻ URL với nhóm. Trước khi lưu thông tin riêng tư, cần bổ sung Supabase Auth, thành viên workspace và chính sách RLS theo người dùng.

## Đưa lên GitHub Pages miễn phí

1. Tạo repository GitHub mới và đưa các tệp trong project vào nhánh `main`.
2. Trong repository, mở **Settings → Pages**.
3. Ở **Build and deployment**, chọn **Deploy from a branch**, nhánh `main`, thư mục `/ (root)`, rồi bấm **Save**.
4. Chờ GitHub Pages hoàn tất deploy và mở đường dẫn được hiển thị trong phần Pages.
5. Trên trang vừa xuất bản, kết nối Supabase như hướng dẫn ở trên.

Đây là trang tĩnh nên không có mật khẩu máy chủ hoặc bí mật backend. Dùng HTTPS (GitHub Pages mặc định cung cấp) khi chia sẻ dữ liệu.

## Tính năng

- Tổng quan việc hôm nay, đang làm, sắp đến hạn và quá hạn.
- Lọc theo trạng thái/ưu tiên, tìm kiếm, gán người phụ trách và xem tải công việc.
- Công việc lặp hằng ngày, hằng tuần hoặc hằng tháng được đánh dấu; hiện cần tạo lượt công việc tiếp theo thủ công.
- Lưu cục bộ, xuất JSON, hoặc đồng bộ một bảng nhóm qua Supabase.

## Giới hạn hiện tại

- Danh sách thành viên mẫu nằm trong giao diện và cần sửa tên trong `index.html` cho nhóm của bạn.
- Bản Supabase hiện dùng một bảng chung và không có đăng nhập, phân quyền thành viên, thông báo đẩy/email hay tự sinh lượt lặp.
- Gói miễn phí của dịch vụ hosting/database có thể thay đổi chính sách theo thời gian; xem trang giá hiện hành của nhà cung cấp trước khi triển khai dài hạn.
