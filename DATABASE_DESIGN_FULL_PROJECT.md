# TÀI LIỆU THIẾT KẾ CƠ SỞ DỮ LIỆU TOÀN DỰ ÁN QLDG (UC-01 → UC-18)

- **File SQL đi kèm:** [DATABASE_SCHEMA_FULL_PROJECT.sql](file:///d:/Xuongptpm/qldg/DATABASE_SCHEMA_FULL_PROJECT.sql)
- **Hệ quản trị CSDL duy nhất:** **MySQL 8.0+ Thuần túy** (`InnoDB`, `utf8mb4_unicode_ci`) — **không cần ghép nối hay dùng thêm bất kỳ Database phụ nào**.
- **Nguyên tắc thiết kế:** Đơn giản, trực quan, dễ đọc, dùng đúng các kiểu dữ liệu cơ bản (`BIGINT`, `INT`, `VARCHAR`, `TEXT`, `DATE`, `DATETIME`, `TINYINT(1)`) và bám sát **100%** tài liệu [overview_qldg (1).md](file:///d:/Xuongptpm/qldg/overview_qldg%20(1).md) cùng [srs (1).md](file:///d:/Xuongptpm/qldg/srs%20(1).md).

---

## 1. Bức tranh Tổng thể: 17 Bảng chia làm 2 Khối rõ rệt

Đúng theo Mục 2 của tài liệu [overview_qldg (1).md](file:///d:/Xuongptpm/qldg/overview_qldg%20(1).md), toàn bộ cơ sở dữ liệu chỉ dùng **17 bảng MySQL** chia thành **2 khối** nối với nhau qua bảng `users`, `subjects` và `subject_user`:

| Khối | Tên bảng | Quy mô thực tế | Phục vụ Use Case | Ý nghĩa ngắn gọn |
| --- | --- | --- | --- | --- |
| **KHỐI 1: GIẢNG DẠY & QUẢN TRỊ NỀN** | `campuses` | 14 dòng | `UC-01`, `UC-06` | Danh sách 14 cơ sở đào tạo FPT Polytechnic |
| | `faculties` | 20 dòng | `UC-03`, `GBR-01` | 20 bộ môn toàn cục dùng chung (không gắn cơ sở) |
| | `campus_faculty` | ~280 dòng | `UC-03`, `GBR-02` | Bật/tắt bộ môn tại cơ sở (`is_active`) & gộp nhóm (`group_key`) |
| | `semesters` | Theo kỳ | `UC-04`, `UC-10` | Kỳ học (`SPRING`, `SUMMER`, `FALL`) và mốc 2 Block |
| | `users` | 2.550 dòng | `UC-01`, `UC-02`, `UC-05`, `UC-06` | Tài khoản nhân sự/giảng viên (Định danh: `email + campus_id`) |
| | `subjects` | 740 dòng | `UC-09` | Danh mục môn học gắn với bộ môn sở hữu (`faculty_id`) |
| | `subject_user` | 85.405 dòng | `UC-07`, `UC-10`, `GBR-03` | Phân công giảng dạy (`Teaching`): 1 lớp + 1 môn + 1 kỳ + 1 block + 1 GV |
| | `calendars` | 1.424.006 dòng | `UC-07`, `UC-08` | Các buổi học cụ thể của từng phân công giảng dạy |
| | `queue_tasks` | Theo lượt import | `UC-07` | Hàng đợi lưu tiến trình import file Excel lịch dạy |
| | `import_rows` | Theo dòng Excel | `UC-08` | Nhật ký đối soát từng dòng khi import (`INSERTED`, `SKIPPED`, `SWAPPED`...) |
| | `new_subject_alerts` | Theo môn mới | `UC-09` | Cảnh báo mã môn mới phát hiện khi import |
| **KHỐI 2: DỰ GIỜ, CHẤM ĐIỂM & BÁO CÁO** | `inspections` | 1.622 dòng | `UC-11`, `UC-13`, `UC-14` | Kế hoạch dự giờ chính thức & đột xuất (mã đuôi `-DX`) |
| | `inspection_details` | 6.253 dòng | `UC-11` → `UC-16` | Từng buổi dự giờ: Lớp dạy + Người được dự + GV1/GV2/GV3 + Nhận xét |
| | `inspection_histories` | Theo thao tác | `UC-14` | Lịch sử trình duyệt kế hoạch (Tạo, Gửi, Yêu cầu sửa, Duyệt, Từ chối) |
| | `questions` | 23 dòng | `UC-16`, `GBR-04` | 23 câu hỏi đánh giá trên phiếu (mỗi câu từ 0 đến 4 điểm) |
| | `evaluations` | 267.122 dòng | `UC-16`, `UC-17`, `UC-18` | Điểm chấm từng câu hỏi (`1 dòng = 1 câu hỏi` của 1 người dự) |
| | `notifications` | Theo thông báo | `UC-07`, `UC-09`, `UC-14` | Thông báo chuông gửi tới người dùng |

---

## 2. Sơ đồ ERD Toàn Dự Án (100% MySQL)

```mermaid
erDiagram
    %% KHỐI 1: KHỐI GIẢNG DẠY
    campuses ||--o{ campus_faculty : "cơ sở nào"
    faculties ||--o{ campus_faculty : "bộ môn nào"
    campuses ||--o{ users : "thuộc cơ sở"
    faculties ||--o{ users : "biên chế hồ sơ"
    semesters ||--o{ users : "kỳ onboard"
    users ||--o{ campus_faculty : "CNBM / TM"
    faculties ||--o{ subjects : "môn của bộ môn"

    subjects ||--o{ subject_user : "dạy môn gì"
    semesters ||--o{ subject_user : "kỳ nào"
    users ||--o{ subject_user : "ai dạy (Teaching)"
    campuses ||--o{ subject_user : "tại cơ sở"

    subject_user ||--o{ calendars : "các buổi học"
    users ||--o{ calendars : "giảng viên buổi"

    campuses ||--o{ queue_tasks : "import tại"
    users ||--o{ queue_tasks : "người tải file"
    queue_tasks ||--o{ import_rows : "kết quả từng dòng"
    queue_tasks ||--o{ new_subject_alerts : "môn mới phát hiện"
    subjects ||--o{ new_subject_alerts : "môn tự tạo"

    %% KHỐI 2: KHỐI DỰ GIỜ & CHẤM ĐIỂM
    campuses ||--o{ inspections : "cơ sở"
    faculties ||--o{ inspections : "bộ môn"
    semesters ||--o{ inspections : "kỳ học"
    users ||--o{ inspections : "người lập"

    inspections ||--o{ inspection_details : "gồm nhiều buổi"
    subject_user ||--o{ inspection_details : "lớp được dự"
    users ||--o{ inspection_details : "người được dự + GV1/2/3"

    inspections ||--o{ inspection_histories : "lịch sử duyệt"
    users ||--o{ inspection_histories : "người thao tác"

    inspection_details ||--o{ evaluations : "điểm từng câu"
    users ||--o{ evaluations : "người chấm"
    questions ||--o{ evaluations : "câu hỏi nào (23 câu)"

    users ||--o{ notifications : "nhận thông báo"
```

---

## 3. Giải thích Dễ hiểu Từng Bảng & Cách MySQL Xử lý Trọn vẹn UC-01 → UC-18

### 3.1. Nhóm Quản trị Cơ sở, Bộ môn & Tài khoản (`UC-01` → `UC-06`)

1. **`campuses` & `faculties` & `campus_faculty` (`GBR-01`, `GBR-02`, `UC-03`, `UC-06`):**
   - `faculties` chỉ lưu 20 bộ môn dùng chung toàn quốc, **không có cột `campus_id`**.
   - `campus_faculty` nối Cơ sở với Bộ môn qua 2 cột cực kỳ dễ hiểu:
     - `is_active` (`1` = bật, `0` = tắt): Khi tạo cơ sở mới ở `UC-06`, hệ thống `INSERT` 20 dòng vào `campus_faculty` với `is_active = 0`. Bộ môn nào có `is_active = 0` sẽ ẩn khỏi mọi màn hình của cơ sở đó.
     - `group_key`: Các bộ môn có cùng `group_key` tại cùng 1 cơ sở (ví dụ `CB`, `TA`, `TT` cùng có `group_key = 'CB'`) hợp thành 1 nhóm do 1 `CNBM` (`cnbm_id`) quản lý.
   - **Câu lệnh SQL lấy phạm vi bộ môn `my_faculties()` (`GBR-02`):**
     - Với `TBDT` / `TCQLDT` / `TP.DT` / `HEAD_OFFICE`:
       ```sql
       SELECT f.* FROM faculties f
       JOIN campus_faculty cf ON cf.faculty_id = f.id
       WHERE cf.campus_id = :campusId AND cf.is_active = 1;
       ```
     - Với `CNBM` (lấy toàn bộ các bộ môn cùng `group_key` tại cơ sở):
       ```sql
       SELECT f.* FROM faculties f
       JOIN campus_faculty cf ON cf.faculty_id = f.id
       WHERE cf.campus_id = :campusId
         AND cf.is_active = 1
         AND cf.group_key = (
             SELECT cf2.group_key FROM campus_faculty cf2
             WHERE cf2.campus_id = :campusId AND cf2.faculty_id = :userFacultyId
         );
       ```

2. **`users` (`UC-01`, `UC-02`, `UC-05`, `UC-06`):**
   - Khóa duy nhất là `UNIQUE (email, campus_id)`: Một giảng viên làm việc ở 2 cơ sở sẽ có 2 dòng tài khoản cùng `email` nhưng khác `campus_id`.
   - **Cấp quyền Head Office (`UC-06`):** Vì quyền Head Office gắn theo `email`, khi cấp quyền chỉ cần 1 lệnh `UPDATE` đơn giản:
     ```sql
     UPDATE users SET head_office = 1 WHERE email = :targetEmail;
     ```
   - **Phát hiện "Dữ liệu cần bổ sung" (`UC-05`):** Khi cần đếm hoặc liệt kê các tài khoản giảng viên sinh tự động từ file import nhưng còn thiếu thông tin (*Họ tên*, *Mã NV*, *Bộ môn*, *Kỳ onboard*, *Loại hợp đồng*):
     ```sql
     SELECT * FROM users
     WHERE campus_id = :campusId
       AND role = 'GV'
       AND (full_name IS NULL OR staff_code IS NULL OR faculty_id IS NULL
            OR onboard_semester_id IS NULL OR contract_type IS NULL);
     ```

3. **`semesters` (`UC-04`):**
   - Lưu `start_date` (Bắt đầu Kỳ = Bắt đầu Block 1), `block1_end`, `block2_start`, `end_date` (Kết thúc Block 2 = Kết thúc Kỳ).
   - Cột `ordinal` là số thứ tự kỳ liên tiếp: `year * 3 + (0 nếu SPRING, 1 nếu SUMMER, 2 nếu FALL)`. Nhờ cột số nguyên này, việc kiểm tra *"nghỉ dạy 6 kỳ liên tiếp, kỳ thứ 7 dạy lại"* chỉ là phép trừ đơn giản: `current_semester.ordinal - last_semester.ordinal >= 7`.

---

### 3.2. Nhóm Import Lịch dạy, Đối soát & Phát hiện Môn mới (`UC-07` → `UC-09`)

1. **`queue_tasks` (`UC-07`):**
   - Khi `TCQLDT` tải file Excel lên, hệ thống lưu file và `INSERT` 1 dòng vào `queue_tasks` với `status = 'PENDING'`.
   - Tiến trình ngầm của ứng dụng quét dòng `status = 'PENDING'` ra xử lý, cập nhật `status = 'PROCESSING'`, tăng dần `progress` (0..100%) và khi xong chuyển thành `DONE` (hoặc `DONE_WITH_ERRORS`), đồng thời `INSERT` thông báo vào bảng `notifications`.

2. **`subject_user` & `calendars` & `import_rows` (`UC-08`):**
   - Mỗi dòng trong `subject_user` là **1 phân công giảng dạy (`Teaching`)**: `UNIQUE (class_code, subject_id, semester_id, block, teacher_id)`.
   - Mỗi dòng trong `calendars` là **1 buổi học cụ thể** của phân công đó: `UNIQUE (teaching_id, teacher_id, date, shift, room)`.
   - **3 bước nhận diện buổi học khi import lại file:**
     - **Bước 1:** Tìm trong `calendars` theo `(teaching_id, session_no)`.
     - **Bước 2:** Nếu không có `session_no`, tìm theo `(teaching_id, date, shift)`.
     - **Bước 3:** Nếu không khớp bước 1 và 2 thì `INSERT` buổi học mới.
   - **Xử lý "Hai buổi hoán đổi ngày cho nhau" (Temp Swap):**
     Vì bảng `calendars` có khóa duy nhất `(teaching_id, teacher_id, date, shift, room)`, nếu Buổi 1 (ngày 20/10) và Buổi 2 (ngày 22/10) đổi ngày cho nhau, ta thực hiện 3 lệnh `UPDATE` tuần tự:
     1. Đưa Buổi 2 sang ngày tạm: `UPDATE calendars SET date = '1970-01-01', shift = 99, room = 'TEMP' WHERE id = :idBuoi2;`
     2. Đổi Buổi 1 sang ngày 22/10: `UPDATE calendars SET date = '2026-10-22' WHERE id = :idBuoi1;`
     3. Đưa Buổi 2 về ngày 20/10: `UPDATE calendars SET date = '2026-10-20', shift = 2, room = 'F201' WHERE id = :idBuoi2;`
   - **Lưu ý quan trọng từ tài liệu (Mục 8 Overview):** Không thêm cột xóa mềm (`deleted_at`) vào `calendars` hay `subject_user`. Khi cần xóa bản ghi trùng/nhầm thì dùng `DELETE` thật (xóa cứng) để giải phóng khóa `UNIQUE` của MySQL.

3. **`subjects` & `new_subject_alerts` (`UC-09`):**
   - Khi import gặp mã môn chưa có trong `subjects`, hệ thống tự `INSERT` vào `subjects` với `auto_created = 1` và ghi 1 dòng vào `new_subject_alerts` (`kind = 'UPDATE_VERSION'` nếu là mã nâng cấp như `COM1081` từ `COM108`, hoặc `kind = 'NEW'` nếu mới hoàn toàn).

---

### 3.3. Nhóm Phân loại Lớp, Lập Kế hoạch, Dự giờ chéo & Phê duyệt (`UC-10` → `UC-14`)

1. **Phân loại lớp thành 3 nhóm (`UC-10`):**
   - Lấy các lớp trong `subject_user` thuộc bộ môn (`subjects.faculty_id`), kỳ, block đang chọn mà **có buổi học thật (`shift BETWEEN 1 AND 6`)** trong bảng `calendars` và **giảng viên thuộc cùng cơ sở**.
   - Kiểm tra lịch sử giảng dạy của cặp `(teacher_id, subject_id)` ở các kỳ có `ordinal < kỳ hiện tại`:
     - Chưa từng dạy kỳ nào trước đó $\rightarrow$ **Nhóm 1: Bắt buộc (Lần đầu dạy)**.
     - Kỳ gần nhất từng dạy cách kỳ hiện tại $\ge 7$ kỳ (`current_ordinal - max_past_ordinal >= 7`) $\rightarrow$ **Nhóm 1: Bắt buộc (Nghỉ 6 kỳ dạy lại)**.
     - Đã có trong `inspection_details` của một kế hoạch chưa hủy (`status <> 'CANCELLED'`) trong cùng Block $\rightarrow$ **Nhóm 3: Đã thuộc kế hoạch**.
     - Còn lại $\rightarrow$ **Nhóm 2: Các lớp khác**.

2. **Lập kế hoạch chính thức (`UC-11`), Dự giờ chéo (`UC-12`), Đột xuất (`UC-13`) & Phê duyệt (`UC-14`):**
   - Bảng `inspections` lưu thông tin kế hoạch: nếu là kế hoạch đột xuất (`unscheduled = 1`), mã `code` có hậu tố **`-DX`** (ví dụ `KH-CNTT-FA26-B1-DX`).
   - Bảng `inspection_details` lưu từng buổi dự giờ:
     - `teacher_id`: Giảng viên đứng lớp được dự giờ.
     - `inspector1_id`, `inspector2_id`, `inspector3_id`: 3 giảng viên đi dự giờ. Cả 3 cột này đều khóa ngoại trực tiếp tới bảng `users(id)` toàn hệ thống, nên có thể gán giảng viên từ bộ môn khác hoặc cơ sở khác (`UC-12`) một cách tự nhiên.
   - Bảng `inspection_histories` lưu lại từng bước chuyển trạng thái (`DRAFT` $\rightarrow$ `SUBMITTED` $\rightarrow$ `APPROVED` / `REJECTED_NEED_EDIT` / `CANCELLED`).

---

### 3.4. Nhóm Chấm điểm 23 Câu hỏi, Quá hạn 72h & Báo cáo Real-time (`UC-15` → `UC-18`)

1. **Chấm điểm Phiếu đánh giá 23 câu hỏi (`questions` & `evaluations` — `GBR-04`, `UC-16`, `UC-17`):**
   - Bảng `questions` lưu 23 câu hỏi tiêu chuẩn (`is_active = 1`, `max_score = 4`).
   - Khi 1 giảng viên đi dự giờ (`inspector_id`) bấm nộp phiếu cho 1 buổi dự giờ (`inspection_detail_id`):
     - Lưu 23 dòng điểm từng câu vào bảng `evaluations` (`UNIQUE (inspection_detail_id, inspector_id, question_id)`).
     - Lưu nhận xét chung vào cột `gv1_note` (hoặc `gv2_note` / `gv3_note`) ngay trên dòng `inspection_details` của buổi đó.
   - **Cách tính Thang điểm Động (`GBR-04`) bằng SQL cực kỳ dễ hiểu:**
     - Điểm tối đa của 1 phiếu hiện hành:
       ```sql
       SELECT COUNT(*) * 4 AS max_total_score,
              (COUNT(*) * 4) * 0.75 AS pass_score_75
       FROM questions WHERE is_active = 1;
       -- Kết quả với 23 câu: max_total_score = 92, pass_score_75 = 69
       ```
     - Tổng điểm của 1 phiếu do 1 người dự chấm:
       ```sql
       SELECT SUM(score) AS sheet_score
       FROM evaluations
       WHERE inspection_detail_id = :detailId AND inspector_id = :inspectorId;
       ```

2. **Kiểm tra Buổi dự giờ Đủ phiếu & Cảnh báo Quá hạn 72 giờ (`GBR-05`, `UC-15`):**
   - Một người dự (`inspector1_id`, `inspector2_id`, `inspector3_id`) được coi là **đã nộp phiếu** khi có bản ghi trong `evaluations` ứng với `inspection_detail_id` đó.
   - Một buổi dự giờ được coi là **Hoàn thành (Đủ phiếu)** khi:
     - `inspector1_id` đã nộp phiếu, **VÀ**
     - `inspector2_id` đã nộp phiếu, **VÀ**
     - `inspector3_id IS NULL` (không phân công GV3) hoặc `inspector3_id` cũng đã nộp phiếu.
   - Một buổi dự giờ bị **Quá hạn 72 giờ** khi:
     - Kế hoạch có `status = 'APPROVED'`, **VÀ**
     - Chưa đủ phiếu như điều kiện trên, **VÀ**
     - Đã qua 72 giờ kể từ `COALESCE(actual_date, planned_date)`:
       ```sql
       TIMESTAMPDIFF(HOUR, COALESCE(d.actual_date, d.planned_date), NOW()) > 72
       ```

3. **Truy vấn Báo cáo Thống kê Real-time (`GBR-03`, `UC-18`):**
   Đúng theo Mục 7 của [overview_qldg (1).md](file:///d:/Xuongptpm/qldg/overview_qldg%20(1).md), báo cáo **luôn tính trực tiếp từ dữ liệu gốc mỗi lần mở trang**, và mẫu số giảng viên của bộ môn đếm theo **giảng viên có lớp dạy môn của bộ môn đó trong Block** (`subject_user` + `subjects.faculty_id`), không đếm theo `users.faculty_id`:
   - **Tổng số GV của bộ môn trong Block (Mẫu số):**
     ```sql
     SELECT COUNT(DISTINCT su.teacher_id) AS total_teachers
     FROM subject_user su
     JOIN subjects s ON s.id = su.subject_id
     JOIN users u ON u.id = su.teacher_id
     WHERE su.campus_id = :campusId
       AND su.semester_id = :semesterId
       AND su.block = :block
       AND s.faculty_id = :facultyId
       AND u.campus_id = :campusId
       AND EXISTS (
           SELECT 1 FROM calendars c
           WHERE c.teaching_id = su.id AND c.shift BETWEEN 1 AND 6
       );
     ```
   - **Chỉ tiêu Cần dự giờ (15% làm tròn lên):** `CEIL(total_teachers * 0.15)`.
   - **Dòng Tổng hợp Cả kỳ (`GBR-03`):** Chỉ cần bỏ điều kiện `AND su.block = :block` trong câu lệnh `COUNT(DISTINCT su.teacher_id)` ở trên — MySQL sẽ tự động đếm mỗi giảng viên đúng 1 lần dù người đó dạy ở cả Block 1 và Block 2.
