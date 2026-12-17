# TÀI LIỆU THIẾT KẾ CƠ SỞ DỮ LIỆU (PHÂN HỆ UC-07 → UC-13)

- **File SQL đi kèm:** [DATABASE_SCHEMA_UC07_UC13.sql](file:///d:/Xuongptpm/qldg/DATABASE_SCHEMA_UC07_UC13.sql)
- **Hệ quản trị CSDL mục tiêu:** **MySQL 8.0+** (Storage Engine: `InnoDB`, Charset: `utf8mb4`, Collation: `utf8mb4_unicode_ci`)
- **Phạm vi nghiệp vụ:** Phân hệ **Quản lý Lịch dạy & Lập/Duyệt Kế hoạch Dự giờ (`UC-07` → `UC-13`)**
- **Độ tương thích:** Khớp **100%** với 15 lớp JPA Entity trong gói `com.fpoly.qldg.domain` của Backend hiện tại.

---

## 1. Kiến trúc tổng thể & Quy mô dữ liệu thực tế

Theo tài liệu [overview_qldg (1).md](file:///d:/Xuongptpm/qldg/overview_qldg%20(1).md) và [srs (1).md](file:///d:/Xuongptpm/qldg/srs%20(1).md), cơ sở dữ liệu phục vụ `UC-07` → `UC-13` được chia thành **3 phân vùng logic** gồm **15 bảng**:

| Phân vùng | Các bảng | Quy mô thực tế (Production) | Vai trò trong `UC-07` → `UC-13` |
| --- | --- | --- | --- |
| **1. Khối Dữ liệu Nền (Prerequisite Master)** | `campuses`, `faculties`, `campus_faculty`, `semesters`, `users`, `subjects` | 14 cơ sở, 20 bộ môn, 2.550 tài khoản, 740 môn học | Xác định phạm vi quyền `my_faculties()` (`GBR-01`, `GBR-02`), đối chiếu mốc thời gian Kỳ/Block và định danh Giảng viên/Môn học khi import. |
| **2. Khối Lịch dạy & Hàng đợi Import (`UC-07`, `UC-08`)** | `subject_user`, `calendars`, `queue_tasks`, `import_rows`, `new_subject_alerts` | 85.405 phân công (`subject_user`), **1.424.006 buổi học (`calendars`)** | Xử lý hàng đợi import nền (`job:import-calendars`), đối soát chống trùng lặp, xử lý Temp Swap và phát hiện mã môn học mới. |
| **3. Khối Kế hoạch Dự giờ & Phê duyệt (`UC-09` → `UC-13`)** | `inspections`, `inspection_details`, `inspection_histories`, `notifications` | 1.622 kế hoạch, 6.253 buổi dự giờ | Phân loại lớp 3 nhóm, tính chỉ tiêu 15% (`GBR-03`), lập kế hoạch chính thức/đột xuất (`-DX`), phân công dự giờ chéo và luồng phê duyệt của TBĐT. |

---

## 2. Sơ đồ Thực thể Liên kết (ERD - Phiên bản UC-07 → UC-13)

```mermaid
erDiagram
    campuses ||--o{ campus_faculty : "cấu hình bộ môn"
    faculties ||--o{ campus_faculty : "thuộc cơ sở"
    campuses ||--o{ users : "có nhân sự"
    faculties ||--o{ users : "biên chế (hồ sơ)"
    users ||--o{ campus_faculty : "làm CNBM / TM"
    faculties ||--o{ subjects : "sở hữu chuyên môn"

    subjects ||--o{ subject_user : "được dạy ở"
    semesters ||--o{ subject_user : "thuộc kỳ"
    users ||--o{ subject_user : "đứng lớp (teacher)"
    campuses ||--o{ subject_user : "tại cơ sở"

    subject_user ||--o{ calendars : "gồm các buổi học"
    users ||--o{ calendars : "giảng dạy buổi"

    campuses ||--o{ queue_tasks : "import tại"
    users ||--o{ queue_tasks : "tải file (uploader)"
    queue_tasks ||--o{ import_rows : "ghi log dòng"
    queue_tasks ||--o{ new_subject_alerts : "phát hiện môn mới"
    subjects ||--o{ new_subject_alerts : "môn tự tạo"

    campuses ||--o{ inspections : "kế hoạch của"
    faculties ||--o{ inspections : "thuộc bộ môn"
    semesters ||--o{ inspections : "trong kỳ"
    users ||--o{ inspections : "lập bởi (creator)"

    inspections ||--o{ inspection_details : "gồm các buổi dự"
    subject_user ||--o{ inspection_details : "lớp được dự"
    users ||--o{ inspection_details : "dự giờ (GV1, GV2, GV3)"

    inspections ||--o{ inspection_histories : "lịch sử duyệt"
    users ||--o{ inspection_histories : "thao tác bởi (actor)"
    users ||--o{ notifications : "nhận thông báo"
```

---

## 3. Đặc tả chi tiết 15 Bảng & Quy tắc Nghiệp vụ Tầng Dữ liệu

### 3.1. Bảng `campuses` (14 Cơ sở đào tạo)
- **Mục đích:** Lưu danh sách 14 cơ sở FPT Polytechnic trên toàn quốc (`dna`, `hn`, `hcm`, `ct`, `tn`, `hp`, `bd`, `th`, `qn`, `dn`, `vt`, `nt`, `bdu`, `gl`).
- **Ràng buộc:** `uk_campuses_code UNIQUE (code)`.

### 3.2. Bảng `faculties` (20 Bộ môn Toàn cục — `GBR-01`)
- **Điểm cốt lõi từ tài liệu ([overview_qldg (1).md](file:///d:/Xuongptpm/qldg/overview_qldg%20(1).md) Mục 3):** Bảng `faculties` là **toàn cục**, dùng chung cho cả 14 cơ sở và **tuyệt đối không có cột `campus_id`**.
- **Ràng buộc:** `uk_faculties_code UNIQUE (code)`.

### 3.3. Bảng `campus_faculty` (Mô hình Bộ môn theo Cơ sở — `GBR-01`, `GBR-02`)
- **Mục đích:** Xác định cơ sở nào có đào tạo bộ môn nào và cách gộp nhóm quản lý.
- **Hai cột quyết định toàn bộ phạm vi `my_faculties()`:**
  1. `is_active` (`BIT(1)`): Nếu `is_active = 0`, bộ môn biến mất hoàn toàn khỏi mọi màn hình tại cơ sở đó.
  2. `group_key` (`VARCHAR(30)`): Các bộ môn có cùng `group_key` tại **cùng một cơ sở** hợp thành một nhóm quản lý do **1 CNBM (`cnbm_id`)** phụ trách (ví dụ tại Đà Nẵng: `CB`, `TA`, `TT` cùng mang `group_key = 'CB'`). `group_key` hoàn toàn độc lập giữa các cơ sở.
- **Ràng buộc:** `uk_campus_faculty UNIQUE (campus_id, faculty_id)`.

### 3.4. Bảng `semesters` (Kỳ học & Mốc 2 Block — `UC-04`, `UC-07`, `UC-10`)
- **Mục đích:** Lưu mốc thời gian của từng học kỳ (`SPRING`, `SUMMER`, `FALL`) và 2 Block trong kỳ.
- **Cột `ordinal` (`INT`):** Tính theo công thức `year * 3 + (SPRING: 0, SUMMER: 1, FALL: 2)`. Dùng trong `UC-09` (SRS `UC-10`) để tính khoảng cách số kỳ nghỉ dạy liên tiếp (`currentSemester.ordinal - lastTaughtSemester.ordinal >= 7` $\Leftrightarrow$ nghỉ 6 kỳ liên tiếp, kỳ thứ 7 dạy lại), không tính theo tháng vì độ dài kỳ không đều nhau.
- **Ràng buộc `CHECK` (MySQL 8.0.16+):**
  $$\text{start\_date} < \text{block1\_end} < \text{block2\_start} < \text{end\_date}$$

### 3.5. Bảng `users` (Tài khoản — 2.550 dòng)
- **Định danh Đa tài khoản ([overview_qldg (1).md](file:///d:/Xuongptpm/qldg/overview_qldg%20(1).md) Mục 8):**
  - Định danh duy nhất là cặp `uk_users_email_campus UNIQUE (email, campus_id)`.
  - Một giảng viên dạy ở 2 cơ sở sẽ có 2 dòng bản ghi trong bảng `users` có cùng `email` nhưng khác `campus_id`.
  - Quyền `head_office` (`BIT(1)`) gắn theo `email` (đồng bộ trên tất cả các dòng có cùng `email`).
  - Cột `staff_code` (`VARCHAR(20)`): Lưu dạng chuỗi để giữ chữ số `0` ở đầu (ví dụ `00246900`).

### 3.6. Bảng `subjects` (Môn học — 740 môn — `UC-08` / SRS `UC-09`)
- **Mục đích:** Lưu danh mục môn học và bộ môn sở hữu (`faculty_id`).
- **Quy tắc nghiệp vụ:**
  - Mọi thống kê và phân loại lớp đều xác định bộ môn thông qua `subjects.faculty_id`, **không** lấy theo `users.faculty_id` (vì có bộ môn như *Ứng dụng phần mềm* có 0 giảng viên biên chế nhưng có 15 giảng viên bộ môn khác sang dạy).
  - Mã môn bản cập nhật (ví dụ `COM1081` so với `COM108`) là một bản ghi riêng biệt (`uk_subjects_code UNIQUE (code)`) để giảng viên dạy môn cập nhật lần đầu được xếp vào diện **Bắt buộc dự giờ**.
  - Cờ `auto_created = 1` đánh dấu môn học do tiến trình import tự động sinh ra khi gặp mã môn lạ, chờ `TCQLDT` đặt tên chính thức.

### 3.7. Bảng `subject_user` (`Teaching` — Phân công giảng dạy — 85.405 dòng)
- **Ý nghĩa tên bảng ([overview_qldg (1).md](file:///d:/Xuongptpm/qldg/overview_qldg%20(1).md) Mục 2.1):** Tên vật lý là `subject_user` nhưng bản chất là một **Phân công giảng dạy (`Teaching`)**.
- **Công thức 1 dòng:** `1 lớp (class_code) + 1 môn (subject_id) + 1 kỳ (semester_id) + 1 block (block) + 1 giảng viên (teacher_id)`.
- **Ràng buộc:** `uk_subject_user_teaching UNIQUE (class_code, subject_id, semester_id, block, teacher_id)`.

### 3.8. Bảng `calendars` (Buổi học cụ thể — 1.424.006 dòng — `UC-08`)
- **Mục đích:** Lưu từng buổi học cụ thể của một phân công `subject_user`.
- **Thiết kế cốt lõi:**
  - Cột `date` lưu kiểu `DATE` (không có giờ); giờ học chính là `shift` (`1..6` là ca học thật trên lớp; `>= 7` là ca tự học online).
  - Cột `session_no` (`INT`) là **danh tính ổn định của buổi học** trong phạm vi một phân công `teaching_id`.
  - **Ràng buộc chống trùng lặp tuyệt đối ở tầng DB:**
    `uk_calendars_unique_session UNIQUE (teaching_id, teacher_id, date, shift, room)`
  - **Cơ chế Temp Swap (`1970-01-01`):** Khi 2 buổi học của cùng 1 lớp hoán đổi ngày/ca cho nhau trong file Excel import lại, hệ thống chuyển buổi đang chiếm chỗ sang giá trị tạm `(date = '1970-01-01', shift = 99, room = 'TEMP_<id>')`, flush xuống MySQL, cập nhật buổi thứ nhất sang vị trí đích, rồi cập nhật buổi thứ hai về vị trí cũ của buổi thứ nhất.
  - **Tuyệt đối không dùng Soft Delete (`deleted_at`)** trên bảng `calendars` vì MySQL InnoDB kiểm tra Unique Index trên cả các bản ghi đã đánh dấu xóa mềm.

### 3.9. Các bảng Hàng đợi & Đối soát Import (`queue_tasks`, `import_rows`, `new_subject_alerts` — `UC-07`, `UC-08`)
- `queue_tasks`: Lưu trạng thái tiến trình bất đồng bộ `job:import-calendars` (`PENDING` $\rightarrow$ `PROCESSING` $\rightarrow$ `DONE` / `DONE_WITH_ERRORS` / `FAILED`) và bộ đếm `total_rows`, `inserted`, `updated`, `skipped`, `errors`, `progress`.
- `import_rows`: Lưu log đối soát từng dòng (`INSERTED`, `SKIPPED`, `UPDATED_ROOM`, `UPDATED_TIME`, `SWAPPED`, `ERROR`) kèm `old_value` và `new_value`. Có Composite Index `idx_import_rows_job_result (job_id, result)` để lọc nhanh và xuất file Excel dòng lỗi.
- `new_subject_alerts`: Lưu cảnh báo mã môn mới phát hiện trong job (`kind = 'UPDATE_VERSION'` kèm `base_code`, hoặc `kind = 'NEW'`).

### 3.10. Các bảng Kế hoạch Dự giờ (`inspections`, `inspection_details`, `inspection_histories` — `UC-09` → `UC-13`)
- `inspections`:
  - Lưu thông tin chung của bản kế hoạch theo `(campus_id, faculty_id, semester_id, block)`.
  - `code` (`UNIQUE`): Định dạng `KH-<Bộ môn>-<Kỳ>-B<Block>-<STT>` (chính thức) hoặc gắn hậu tố **`-DX`** (`KH-<Bộ môn>-<Kỳ>-B<Block>-DX` khi `unscheduled = 1`).
  - Vòng đời trạng thái (`status`): `DRAFT` $\rightarrow$ `SUBMITTED` $\rightarrow$ `APPROVED` | `REJECTED_NEED_EDIT` | `CANCELLED`.
- `inspection_details`:
  - Lưu từng buổi dự giờ thuộc kế hoạch: `teaching_id`, `planned_date`, `shift` (`1..6`), `inspector1_id` (bắt buộc), `inspector2_id` (bắt buộc), `inspector3_id` (tùy chọn), và `reason` (bắt buộc khi `unscheduled = 1`).
  - Các khóa ngoại `inspector1_id`, `inspector2_id`, `inspector3_id` trỏ tới bảng `users(id)` mà không khóa cứng `campus_id`, cho phép **phân công dự giờ chéo bộ môn và chéo cơ sở** (`UC-11`).
  - Ràng buộc `chk_id_distinct_inspectors` ở tầng MySQL đảm bảo 3 vị trí `GV1`, `GV2`, `GV3` trong cùng 1 buổi dự giờ không bao giờ trùng nhau.
- `inspection_histories`:
  - Lưu vết kiểm toán (Audit Trail) toàn bộ các bước trình duyệt giữa `CNBM`/`TM` và `TBĐT`.

---

## 4. Chiến lược Đánh chỉ mục (Indexing Strategy) cho 1,42 triệu dòng trên MySQL 8.0

Để đảm bảo thời gian phản hồi dưới **100ms** khi phân loại lớp (`UC-09`) và đối soát lịch dạy (`UC-08`) trên quy mô 1.424.006 dòng `calendars` và 85.405 dòng `subject_user`:

1. **`idx_calendars_teaching_session_no (teaching_id, session_no)`:** Giúp Bước 1 của thuật toán đối soát buổi học (`UC-08` — tìm theo số thứ tự buổi) truy xuất trực tiếp dạng *Index Lookup* $O(\log N)$ thay vì quét bảng.
2. **`idx_calendars_teaching_date_shift (teaching_id, date, shift)`:** Phục vụ Bước 2 (Fallback theo ngày + ca) và kiểm tra xung đột trước khi thực hiện *Temp Swap*.
3. **`idx_calendars_valid_shift (teaching_id, shift, date)`:** Là *Covering Index* giúp truy vấn kiểm tra lớp có buổi học thật (`shift BETWEEN 1 AND 6`) hoàn thành ngay trên cây B+Tree mà không cần đọc xuống Data Page.
4. **`idx_su_teacher_subject (teacher_id, subject_id, semester_id)`:** Tối ưu hóa truy vấn lịch sử giảng dạy của cặp `(Giảng viên, Môn học)` qua các kỳ trước để phân loại nhóm **Bắt buộc dự giờ** (lần đầu dạy hoặc nghỉ 6 kỳ liên tiếp).
