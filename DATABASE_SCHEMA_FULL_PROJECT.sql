-- =================================================================================
-- HỆ THỐNG QUẢN LÝ DỰ GIỜ (QLDG) - TRƯỜNG CAO ĐẲNG FPT POLYTECHNIC
-- FILE SQL: DATABASE_SCHEMA_FULL_PROJECT.sql
-- PHẠM VI: TOÀN BỘ DỰ ÁN TỪ ĐẦU ĐẾN CUỐI (UC-01 -> UC-18)
-- HỆ QUẢN TRỊ CSDL: 100% MySQL 8.0+ Thuần túy (InnoDB, utf8mb4_unicode_ci)
-- NGUYÊN TẮC THIẾT KẾ: Rõ ràng, dễ hiểu, bám sát 100% tài liệu Overview & SRS
-- =================================================================================

SET NAMES utf8mb4;
SET FOREIGN_KEY_CHECKS = 0;

CREATE DATABASE IF NOT EXISTS `qldg_fpoly`
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

USE `qldg_fpoly`;

-- =================================================================================
-- KHỐI 1: QUẢN TRỊ NỀN & LỊCH GIẢNG DẠY (UC-01 -> UC-09)
-- Mô tả: Cơ sở nào, Bộ môn nào, Ai dạy môn gì, Ở đâu, Khi nào
-- =================================================================================

-- 1. Bảng campuses: 14 Cơ sở đào tạo (UC-01, UC-06)
DROP TABLE IF EXISTS `campuses`;
CREATE TABLE `campuses` (
  `id` BIGINT NOT NULL AUTO_INCREMENT COMMENT 'Khóa chính tự tăng',
  `code` VARCHAR(20) NOT NULL COMMENT 'Mã cơ sở viết thường (dna, hn, hcm, ct, tn...)',
  `name` VARCHAR(255) NOT NULL COMMENT 'Tên cơ sở đào tạo',
  `address` VARCHAR(255) DEFAULT NULL COMMENT 'Địa chỉ cơ sở',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_campuses_code` (`code`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
COMMENT='Danh mục 14 cơ sở đào tạo FPT Polytechnic';

-- 2. Bảng faculties: 20 Bộ môn toàn cục (GBR-01: Dùng chung toàn hệ thống, KHÔNG có cột campus_id)
DROP TABLE IF EXISTS `faculties`;
CREATE TABLE `faculties` (
  `id` BIGINT NOT NULL AUTO_INCREMENT COMMENT 'Khóa chính tự tăng',
  `code` VARCHAR(20) NOT NULL COMMENT 'Mã bộ môn (CNTT, CB, TA, TT, TKDH, QTKD...)',
  `name` VARCHAR(255) NOT NULL COMMENT 'Tên bộ môn',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_faculties_code` (`code`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
COMMENT='Danh mục 20 bộ môn toàn cục dùng chung cho cả 14 cơ sở';

-- 3. Bảng semesters: Kỳ học và mốc thời gian 2 Block (UC-04)
-- Quy tắc: Bắt đầu Kỳ = Bắt đầu Block 1 < Kết thúc Block 1 < Bắt đầu Block 2 < Kết thúc Block 2 = Kết thúc Kỳ
DROP TABLE IF EXISTS `semesters`;
CREATE TABLE `semesters` (
  `id` BIGINT NOT NULL AUTO_INCREMENT COMMENT 'Khóa chính tự tăng',
  `term` VARCHAR(10) NOT NULL COMMENT 'Tên kỳ: SPRING | SUMMER | FALL',
  `year` INT NOT NULL COMMENT 'Năm học (VD: 2026)',
  `ordinal` INT NOT NULL COMMENT 'Số thứ tự kỳ = year*3 + (SPRING:0, SUMMER:1, FALL:2) để tính khoảng cách nghỉ 6 kỳ',
  `start_date` DATE DEFAULT NULL COMMENT 'Ngày bắt đầu Kỳ (cũng là ngày bắt đầu Block 1)',
  `block1_end` DATE DEFAULT NULL COMMENT 'Ngày kết thúc Block 1',
  `block2_start` DATE DEFAULT NULL COMMENT 'Ngày bắt đầu Block 2',
  `end_date` DATE DEFAULT NULL COMMENT 'Ngày kết thúc Kỳ (cũng là ngày kết thúc Block 2)',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_semesters_term_year` (`term`, `year`),
  KEY `idx_semesters_ordinal` (`ordinal`),
  KEY `idx_semesters_dates` (`start_date`, `end_date`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
COMMENT='Kỳ học và mốc thời gian 2 Block (UC-04)';

-- 4. Bảng users: 2.550 Tài khoản người dùng (UC-01, UC-02, UC-05, UC-06)
-- Lưu ý: Định danh đăng nhập là (email + campus_id). Một người dạy ở 2 cơ sở sẽ có 2 dòng cùng email.
DROP TABLE IF EXISTS `users`;
CREATE TABLE `users` (
  `id` BIGINT NOT NULL AUTO_INCREMENT COMMENT 'Khóa chính tự tăng',
  `account` VARCHAR(50) NOT NULL COMMENT 'Tài khoản (VD: loanth, tuanna, dungpt, namnv)',
  `email` VARCHAR(255) NOT NULL COMMENT 'Email đăng nhập Google (@fpt.edu.vn)',
  `full_name` VARCHAR(255) DEFAULT NULL COMMENT 'Họ và tên (có thể trống nếu tài khoản tự sinh khi import, chờ bổ sung ở UC-05)',
  `staff_code` VARCHAR(20) DEFAULT NULL COMMENT 'Mã nhân viên lưu dạng chuỗi để giữ số 0 ở đầu (VD: 00246900)',
  `role` VARCHAR(20) NOT NULL COMMENT 'Vai trò: HEAD_OFFICE | TBDT | TCQLDT | TP.DT | CNBM | TM | GV',
  `campus_id` BIGINT NOT NULL COMMENT 'Thuộc cơ sở nào',
  `faculty_id` BIGINT DEFAULT NULL COMMENT 'Bộ môn biên chế trên hồ sơ nhân sự',
  `onboard_semester_id` BIGINT DEFAULT NULL COMMENT 'Kỳ bắt đầu làm việc / onboard (UC-02, UC-05)',
  `contract_type` VARCHAR(20) DEFAULT NULL COMMENT 'Loại hợp đồng: CO_HUU | THINH_GIANG (UC-02, UC-05)',
  `active` TINYINT(1) NOT NULL DEFAULT 1 COMMENT '1 = Đang hoạt động, 0 = Ngừng hoạt động',
  `head_office` TINYINT(1) NOT NULL DEFAULT 0 COMMENT '1 = Có quyền Super Admin (Head Office) gắn theo email (UC-06)',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_users_email_campus` (`email`, `campus_id`),
  KEY `idx_users_campus_account` (`campus_id`, `account`),
  KEY `idx_users_campus_faculty` (`campus_id`, `faculty_id`),
  KEY `idx_users_email` (`email`),
  KEY `idx_users_search` (`active`, `account`, `full_name`),
  CONSTRAINT `fk_users_campus` FOREIGN KEY (`campus_id`) REFERENCES `campuses` (`id`),
  CONSTRAINT `fk_users_faculty` FOREIGN KEY (`faculty_id`) REFERENCES `faculties` (`id`),
  CONSTRAINT `fk_users_onboard_semester` FOREIGN KEY (`onboard_semester_id`) REFERENCES `semesters` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
COMMENT='Tài khoản người dùng trên 14 cơ sở (UC-01, UC-02, UC-05, UC-06)';

-- 5. Bảng campus_faculty: Cấu hình Cơ cấu Bộ môn theo Cơ sở (GBR-01, GBR-02, UC-03)
-- Giải quyết câu hỏi: Cơ sở nào đào tạo bộ môn nào (is_active) và gộp nhóm quản lý ra sao (group_key)
DROP TABLE IF EXISTS `campus_faculty`;
CREATE TABLE `campus_faculty` (
  `id` BIGINT NOT NULL AUTO_INCREMENT COMMENT 'Khóa chính tự tăng',
  `campus_id` BIGINT NOT NULL COMMENT 'Cơ sở đào tạo',
  `faculty_id` BIGINT NOT NULL COMMENT 'Bộ môn toàn cục',
  `is_active` TINYINT(1) NOT NULL DEFAULT 1 COMMENT '1 = Cơ sở có đào tạo bộ môn này; 0 = Tắt (ẩn khỏi mọi màn hình của cơ sở)',
  `group_key` VARCHAR(30) DEFAULT NULL COMMENT 'Tên nhóm bộ môn dùng chung 1 CNBM tại cơ sở (VD: CB gộp Cơ bản + Tiếng Anh + Tiếng Trung)',
  `cnbm_id` BIGINT DEFAULT NULL COMMENT 'Tài khoản Chủ nhiệm bộ môn phụ trách nhóm group_key này',
  `tm_id` BIGINT DEFAULT NULL COMMENT 'Tài khoản Trưởng môn phụ trách bộ môn con này',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_campus_faculty` (`campus_id`, `faculty_id`),
  KEY `idx_cf_campus_active_group` (`campus_id`, `is_active`, `group_key`),
  KEY `idx_cf_cnbm` (`campus_id`, `cnbm_id`),
  KEY `idx_cf_tm` (`campus_id`, `tm_id`),
  CONSTRAINT `fk_cf_campus` FOREIGN KEY (`campus_id`) REFERENCES `campuses` (`id`),
  CONSTRAINT `fk_cf_faculty` FOREIGN KEY (`faculty_id`) REFERENCES `faculties` (`id`),
  CONSTRAINT `fk_cf_cnbm` FOREIGN KEY (`cnbm_id`) REFERENCES `users` (`id`),
  CONSTRAINT `fk_cf_tm` FOREIGN KEY (`tm_id`) REFERENCES `users` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
COMMENT='Cấu hình bật/tắt bộ môn và nhóm quản lý group_key tại từng cơ sở (UC-03)';

-- 6. Bảng subjects: 740 Môn học (UC-09)
DROP TABLE IF EXISTS `subjects`;
CREATE TABLE `subjects` (
  `id` BIGINT NOT NULL AUTO_INCREMENT COMMENT 'Khóa chính tự tăng',
  `code` VARCHAR(20) NOT NULL COMMENT 'Mã môn học (VD: COM108, COM1081 - bản cập nhật tính là môn riêng)',
  `name` VARCHAR(255) NOT NULL COMMENT 'Tên môn học (hoặc [Chưa đặt tên - Mã môn] khi mới tự sinh từ file import)',
  `faculty_id` BIGINT NOT NULL COMMENT 'Bộ môn sở hữu môn học - quyết định lớp thuộc bộ môn nào khi lập kế hoạch và báo cáo',
  `auto_created` TINYINT(1) NOT NULL DEFAULT 0 COMMENT '1 = Do hệ thống tự tạo khi import gặp mã môn lạ, chờ TC&QLĐT đặt tên (UC-09)',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_subjects_code` (`code`),
  KEY `idx_subjects_faculty` (`faculty_id`),
  CONSTRAINT `fk_subjects_faculty` FOREIGN KEY (`faculty_id`) REFERENCES `faculties` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
COMMENT='Danh mục 740 môn học gắn với bộ môn sở hữu (UC-09)';

-- 7. Bảng subject_user: 85.405 Phân công giảng dạy (trong code gọi là Teaching) (UC-07, UC-10, GBR-03)
-- 1 dòng = 1 lớp + 1 môn + 1 kỳ + 1 block + 1 giảng viên
DROP TABLE IF EXISTS `subject_user`;
CREATE TABLE `subject_user` (
  `id` BIGINT NOT NULL AUTO_INCREMENT COMMENT 'Khóa chính tự tăng (teaching_id)',
  `class_code` VARCHAR(30) NOT NULL COMMENT 'Mã lớp học phần (VD: WD18301, CP18301)',
  `subject_id` BIGINT NOT NULL COMMENT 'Môn học giảng dạy',
  `semester_id` BIGINT NOT NULL COMMENT 'Kỳ học',
  `block` INT NOT NULL COMMENT 'Block 1 hoặc Block 2',
  `teacher_id` BIGINT NOT NULL COMMENT 'Giảng viên đứng lớp',
  `campus_id` BIGINT NOT NULL COMMENT 'Cơ sở của lớp học phần',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_subject_user_teaching` (`class_code`, `subject_id`, `semester_id`, `block`, `teacher_id`),
  KEY `idx_su_campus_sem_block` (`campus_id`, `semester_id`, `block`),
  KEY `idx_su_teacher_subject` (`teacher_id`, `subject_id`, `semester_id`),
  KEY `idx_su_subject` (`subject_id`),
  CONSTRAINT `fk_su_subject` FOREIGN KEY (`subject_id`) REFERENCES `subjects` (`id`),
  CONSTRAINT `fk_su_semester` FOREIGN KEY (`semester_id`) REFERENCES `semesters` (`id`),
  CONSTRAINT `fk_su_teacher` FOREIGN KEY (`teacher_id`) REFERENCES `users` (`id`),
  CONSTRAINT `fk_su_campus` FOREIGN KEY (`campus_id`) REFERENCES `campuses` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
COMMENT='Phân công giảng dạy (Teaching): 1 dòng = 1 lớp + 1 môn + 1 kỳ + 1 block + 1 giảng viên';

-- 8. Bảng calendars: 1.424.006 Buổi học cụ thể của phân công (UC-07, UC-08)
-- Danh tính ổn định của buổi học là (teaching_id, session_no), không phải ngày.
DROP TABLE IF EXISTS `calendars`;
CREATE TABLE `calendars` (
  `id` BIGINT NOT NULL AUTO_INCREMENT COMMENT 'Khóa chính tự tăng',
  `teaching_id` BIGINT NOT NULL COMMENT 'Thuộc phân công giảng dạy nào (subject_user.id)',
  `teacher_id` BIGINT NOT NULL COMMENT 'Giảng viên dạy buổi học',
  `date` DATE NOT NULL COMMENT 'Ngày học kiểu DATE (không có giờ); ngày 1970-01-01 dùng tạm khi Temp Swap 2 buổi đổi ngày',
  `shift` INT NOT NULL COMMENT 'Ca học: 1..6 là ca học thật; >=7 là tự học online; 99 là ca tạm khi Temp Swap',
  `room` VARCHAR(30) NOT NULL COMMENT 'Phòng học (VD: F201, L102)',
  `session_no` INT DEFAULT NULL COMMENT 'Số thứ tự buổi học trong phân công (Buổi 1, Buổi 2...)',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_calendars_unique_session` (`teaching_id`, `teacher_id`, `date`, `shift`, `room`),
  KEY `idx_calendars_teaching_session_no` (`teaching_id`, `session_no`),
  KEY `idx_calendars_teaching_date_shift` (`teaching_id`, `date`, `shift`),
  KEY `idx_calendars_valid_shift` (`teaching_id`, `shift`, `date`),
  CONSTRAINT `fk_calendars_teaching` FOREIGN KEY (`teaching_id`) REFERENCES `subject_user` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_calendars_teacher` FOREIGN KEY (`teacher_id`) REFERENCES `users` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
COMMENT='Buổi học cụ thể của từng phân công giảng dạy (1.424.006 dòng thực tế)';

-- 9. Bảng queue_tasks: Hàng đợi xử lý nền khi Import file Excel lịch dạy (UC-07)
DROP TABLE IF EXISTS `queue_tasks`;
CREATE TABLE `queue_tasks` (
  `id` BIGINT NOT NULL AUTO_INCREMENT COMMENT 'Khóa chính tự tăng (job_id)',
  `file_name` VARCHAR(255) DEFAULT NULL COMMENT 'Tên file Excel tải lên',
  `stored_path` VARCHAR(500) DEFAULT NULL COMMENT 'Đường dẫn lưu file trên máy chủ',
  `file_size` BIGINT NOT NULL DEFAULT 0 COMMENT 'Kích thước file (bytes)',
  `campus_id` BIGINT NOT NULL COMMENT 'Cơ sở thực hiện import',
  `uploader_id` BIGINT NOT NULL COMMENT 'Tài khoản TC&QLĐT tải file lên',
  `status` VARCHAR(20) DEFAULT 'PENDING' COMMENT 'Trạng thái: PENDING | PROCESSING | DONE | DONE_WITH_ERRORS | FAILED',
  `total_rows` INT NOT NULL DEFAULT 0 COMMENT 'Tổng số dòng trong file',
  `inserted` INT NOT NULL DEFAULT 0 COMMENT 'Số buổi thêm mới',
  `updated` INT NOT NULL DEFAULT 0 COMMENT 'Số buổi cập nhật phòng / ngày / hoán đổi',
  `skipped` INT NOT NULL DEFAULT 0 COMMENT 'Số buổi trùng hoàn toàn được bỏ qua',
  `errors` INT NOT NULL DEFAULT 0 COMMENT 'Số dòng bị lỗi',
  `progress` INT NOT NULL DEFAULT 0 COMMENT 'Phần trăm tiến độ (0..100)',
  `message` VARCHAR(500) DEFAULT NULL COMMENT 'Thông báo tổng kết kết quả xử lý',
  `created_at` DATETIME DEFAULT CURRENT_TIMESTAMP COMMENT 'Thời điểm tải file lên',
  `finished_at` DATETIME DEFAULT NULL COMMENT 'Thời điểm xử lý xong',
  PRIMARY KEY (`id`),
  KEY `idx_queue_tasks_campus_created` (`campus_id`, `created_at`),
  KEY `idx_queue_tasks_status` (`status`),
  CONSTRAINT `fk_qt_campus` FOREIGN KEY (`campus_id`) REFERENCES `campuses` (`id`),
  CONSTRAINT `fk_qt_uploader` FOREIGN KEY (`uploader_id`) REFERENCES `users` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
COMMENT='Hàng đợi lưu tiến trình import lịch dạy chạy ngầm (UC-07)';

-- 10. Bảng import_rows: Kết quả đối soát từng dòng của file Import (UC-08)
DROP TABLE IF EXISTS `import_rows`;
CREATE TABLE `import_rows` (
  `id` BIGINT NOT NULL AUTO_INCREMENT COMMENT 'Khóa chính tự tăng',
  `job_id` BIGINT NOT NULL COMMENT 'Thuộc lần import nào (queue_tasks.id)',
  `row_no` INT NOT NULL COMMENT 'Dòng số mấy trong file Excel',
  `class_code` VARCHAR(255) DEFAULT NULL COMMENT 'Mã lớp',
  `subject_code` VARCHAR(255) DEFAULT NULL COMMENT 'Mã môn',
  `teacher_account` VARCHAR(255) DEFAULT NULL COMMENT 'Tài khoản giảng viên',
  `session_no` INT DEFAULT NULL COMMENT 'Số thứ tự buổi học',
  `result` VARCHAR(20) DEFAULT NULL COMMENT 'INSERTED | SKIPPED | UPDATED_ROOM | UPDATED_TIME | SWAPPED | ERROR',
  `old_value` VARCHAR(255) DEFAULT NULL COMMENT 'Giá trị cũ trước khi cập nhật',
  `new_value` VARCHAR(255) DEFAULT NULL COMMENT 'Giá trị mới sau khi cập nhật',
  `message` VARCHAR(500) DEFAULT NULL COMMENT 'Mô tả kết quả hoặc lý do lỗi',
  PRIMARY KEY (`id`),
  KEY `idx_import_rows_job_result` (`job_id`, `result`),
  CONSTRAINT `fk_ir_job` FOREIGN KEY (`job_id`) REFERENCES `queue_tasks` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
COMMENT='Chi tiết kết quả đối soát từng dòng khi import lịch dạy (UC-08)';

-- 11. Bảng new_subject_alerts: Cảnh báo môn học mới phát hiện khi Import (UC-09)
DROP TABLE IF EXISTS `new_subject_alerts`;
CREATE TABLE `new_subject_alerts` (
  `id` BIGINT NOT NULL AUTO_INCREMENT COMMENT 'Khóa chính tự tăng',
  `job_id` BIGINT NOT NULL COMMENT 'Thuộc lần import nào (queue_tasks.id)',
  `subject_id` BIGINT NOT NULL COMMENT 'Môn học mới vừa được hệ thống tự động tạo (subjects.id)',
  `kind` VARCHAR(20) DEFAULT NULL COMMENT 'UPDATE_VERSION (bản cập nhật VD COM1081 từ COM108) | NEW (môn mới hoàn toàn)',
  `base_code` VARCHAR(255) DEFAULT NULL COMMENT 'Mã môn gốc nếu là bản cập nhật (VD: COM108)',
  `class_count` INT NOT NULL DEFAULT 0 COMMENT 'Số lớp học phần dạy môn mới này trong file import',
  PRIMARY KEY (`id`),
  KEY `idx_nsa_job` (`job_id`),
  CONSTRAINT `fk_nsa_job` FOREIGN KEY (`job_id`) REFERENCES `queue_tasks` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_nsa_subject` FOREIGN KEY (`subject_id`) REFERENCES `subjects` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
COMMENT='Cảnh báo phát hiện mã môn học mới khi import lịch dạy (UC-09)';


-- =================================================================================
-- KHỐI 2: DỰ GIỜ, CHẤM ĐIỂM PHIẾU 23 CÂU HỎI & BÁO CÁO (UC-10 -> UC-18)
-- Mô tả: Ai dự giờ ai, Ngày ca nào, Chấm bao nhiêu điểm và Thống kê độ phủ 15%
-- =================================================================================

-- 12. Bảng inspections: 1.622 Kế hoạch dự giờ (Chính thức & Đột xuất -DX) (UC-11, UC-13, UC-14)
DROP TABLE IF EXISTS `inspections`;
CREATE TABLE `inspections` (
  `id` BIGINT NOT NULL AUTO_INCREMENT COMMENT 'Khóa chính tự tăng',
  `code` VARCHAR(60) NOT NULL COMMENT 'Mã kế hoạch duy nhất (VD: KH-CNTT-FA26-B1-001 hoặc KH-CNTT-FA26-B1-DX)',
  `campus_id` BIGINT NOT NULL COMMENT 'Cơ sở lập kế hoạch',
  `faculty_id` BIGINT NOT NULL COMMENT 'Bộ môn của kế hoạch',
  `semester_id` BIGINT NOT NULL COMMENT 'Kỳ học',
  `block` INT NOT NULL COMMENT 'Block 1 hoặc Block 2',
  `creator_id` BIGINT NOT NULL COMMENT 'Người lập kế hoạch (CNBM / TM / TBĐT)',
  `status` VARCHAR(25) DEFAULT 'DRAFT' COMMENT 'DRAFT | SUBMITTED | APPROVED | REJECTED_NEED_EDIT | CANCELLED',
  `unscheduled` TINYINT(1) NOT NULL DEFAULT 0 COMMENT '0 = Kế hoạch chính thức; 1 = Kế hoạch đột xuất (mã có đuôi -DX)',
  `last_note` VARCHAR(1000) DEFAULT NULL COMMENT 'Ghi chú gần nhất của TBĐT khi yêu cầu sửa hoặc từ chối',
  `created_at` DATETIME DEFAULT CURRENT_TIMESTAMP COMMENT 'Thời điểm tạo kế hoạch',
  `submitted_at` DATETIME DEFAULT NULL COMMENT 'Thời điểm gửi trình duyệt TBĐT',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_inspections_code` (`code`),
  KEY `idx_inspections_filter` (`campus_id`, `semester_id`, `block`, `faculty_id`, `status`),
  CONSTRAINT `fk_insp_campus` FOREIGN KEY (`campus_id`) REFERENCES `campuses` (`id`),
  CONSTRAINT `fk_insp_faculty` FOREIGN KEY (`faculty_id`) REFERENCES `faculties` (`id`),
  CONSTRAINT `fk_insp_semester` FOREIGN KEY (`semester_id`) REFERENCES `semesters` (`id`),
  CONSTRAINT `fk_insp_creator` FOREIGN KEY (`creator_id`) REFERENCES `users` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
COMMENT='Kế hoạch dự giờ chính thức và đột xuất (-DX) (1.622 kế hoạch)';

-- 13. Bảng inspection_details: 6.253 Buổi dự giờ (UC-11, UC-12, UC-13, UC-15, UC-16)
-- Đúng sơ đồ Overview 2.2: Mỗi buổi dự giờ gắn với phân công lớp dạy và tham chiếu 4 lần tới users:
-- 1 người được dự (teacher_id) + tối đa 3 người đi dự (inspector1_id, inspector2_id, inspector3_id).
DROP TABLE IF EXISTS `inspection_details`;
CREATE TABLE `inspection_details` (
  `id` BIGINT NOT NULL AUTO_INCREMENT COMMENT 'Khóa chính tự tăng',
  `inspection_id` BIGINT NOT NULL COMMENT 'Thuộc kế hoạch dự giờ nào (inspections.id)',
  `teaching_id` BIGINT NOT NULL COMMENT 'Lớp học phần được dự giờ (subject_user.id)',
  `teacher_id` BIGINT DEFAULT NULL COMMENT 'Giảng viên đứng lớp được dự giờ (users.id)',
  `planned_date` DATE DEFAULT NULL COMMENT 'Ngày dự kiến dự giờ (chọn từ các buổi học thật ca 1..6)',
  `actual_date` DATE DEFAULT NULL COMMENT 'Ngày thực tế dự giờ (nếu có, dùng để tính mốc quá hạn 72h theo GBR-05)',
  `shift` INT DEFAULT NULL COMMENT 'Ca dự giờ (1..6)',
  `room` VARCHAR(30) DEFAULT NULL COMMENT 'Phòng học dự giờ',
  `inspector1_id` BIGINT DEFAULT NULL COMMENT 'Giảng viên đi dự giờ 1 (bắt buộc - hỗ trợ dự giờ chéo bộ môn/cơ sở)',
  `inspector2_id` BIGINT DEFAULT NULL COMMENT 'Giảng viên đi dự giờ 2 (bắt buộc - hỗ trợ dự giờ chéo bộ môn/cơ sở)',
  `inspector3_id` BIGINT DEFAULT NULL COMMENT 'Giảng viên đi dự giờ 3 (tùy chọn)',
  `reason` VARCHAR(500) DEFAULT NULL COMMENT 'Lý do dự giờ (bắt buộc nhập đối với kế hoạch đột xuất -DX)',
  `gv1_note` TEXT DEFAULT NULL COMMENT 'Nhận xét chung của GV1 khi nộp phiếu đánh giá (UC-16)',
  `gv2_note` TEXT DEFAULT NULL COMMENT 'Nhận xét chung của GV2 khi nộp phiếu đánh giá (UC-16)',
  `gv3_note` TEXT DEFAULT NULL COMMENT 'Nhận xét chung của GV3 khi nộp phiếu đánh giá (UC-16)',
  PRIMARY KEY (`id`),
  KEY `idx_id_inspection` (`inspection_id`),
  KEY `idx_id_teaching` (`teaching_id`),
  KEY `idx_id_teacher` (`teacher_id`),
  KEY `idx_id_inspector1` (`inspector1_id`),
  KEY `idx_id_inspector2` (`inspector2_id`),
  KEY `idx_id_inspector3` (`inspector3_id`),
  KEY `idx_id_dates` (`planned_date`, `actual_date`),
  CONSTRAINT `fk_id_inspection` FOREIGN KEY (`inspection_id`) REFERENCES `inspections` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_id_teaching` FOREIGN KEY (`teaching_id`) REFERENCES `subject_user` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_id_teacher` FOREIGN KEY (`teacher_id`) REFERENCES `users` (`id`),
  CONSTRAINT `fk_id_inspector1` FOREIGN KEY (`inspector1_id`) REFERENCES `users` (`id`),
  CONSTRAINT `fk_id_inspector2` FOREIGN KEY (`inspector2_id`) REFERENCES `users` (`id`),
  CONSTRAINT `fk_id_inspector3` FOREIGN KEY (`inspector3_id`) REFERENCES `users` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
COMMENT='Chi tiết từng buổi dự giờ (6.253 buổi): người được dự + GV1, GV2, GV3';

-- 14. Bảng inspection_histories: Lịch sử phê duyệt kế hoạch (UC-14)
DROP TABLE IF EXISTS `inspection_histories`;
CREATE TABLE `inspection_histories` (
  `id` BIGINT NOT NULL AUTO_INCREMENT COMMENT 'Khóa chính tự tăng',
  `inspection_id` BIGINT NOT NULL COMMENT 'Thuộc kế hoạch dự giờ nào (inspections.id)',
  `action` VARCHAR(25) DEFAULT NULL COMMENT 'CREATED | SAVED | SUBMITTED | APPROVED | REJECTED_NEED_EDIT | CANCELLED',
  `note` VARCHAR(1000) DEFAULT NULL COMMENT 'Ghi chú trình duyệt / yêu cầu sửa / lý do từ chối',
  `actor_id` BIGINT NOT NULL COMMENT 'Người thực hiện thao tác',
  `created_at` DATETIME DEFAULT CURRENT_TIMESTAMP COMMENT 'Thời điểm thực hiện',
  PRIMARY KEY (`id`),
  KEY `idx_ih_inspection_created` (`inspection_id`, `created_at`),
  CONSTRAINT `fk_ih_inspection` FOREIGN KEY (`inspection_id`) REFERENCES `inspections` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_ih_actor` FOREIGN KEY (`actor_id`) REFERENCES `users` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
COMMENT='Dòng thời gian lịch sử trình duyệt kế hoạch dự giờ (UC-14)';

-- 15. Bảng questions: 23 Câu hỏi tiêu chuẩn trên phiếu đánh giá (GBR-04, UC-16)
-- Quy tắc GBR-04: Mỗi câu từ 0..4 điểm. Hiện có 23 câu -> tối đa 92 điểm, mốc đạt 75% = 69 điểm.
DROP TABLE IF EXISTS `questions`;
CREATE TABLE `questions` (
  `id` BIGINT NOT NULL AUTO_INCREMENT COMMENT 'Khóa chính tự tăng',
  `code` VARCHAR(10) NOT NULL COMMENT 'Mã câu hỏi (c1 .. c23)',
  `order_no` INT NOT NULL COMMENT 'Số thứ tự câu hỏi trên phiếu (1 .. 23)',
  `group_code` VARCHAR(10) NOT NULL COMMENT 'Nhóm tiêu chí: I | II | III | IV',
  `group_title` VARCHAR(255) NOT NULL COMMENT 'Tên nhóm tiêu chí',
  `content` VARCHAR(500) NOT NULL COMMENT 'Nội dung câu hỏi đánh giá',
  `max_score` INT NOT NULL DEFAULT 4 COMMENT 'Điểm tối đa của 1 câu hỏi (mặc định = 4)',
  `is_active` TINYINT(1) NOT NULL DEFAULT 1 COMMENT '1 = Đang sử dụng trên phiếu; 0 = Ngừng sử dụng',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_questions_code` (`code`),
  KEY `idx_questions_active_order` (`is_active`, `order_no`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
COMMENT='Danh mục 23 câu hỏi trên phiếu đánh giá dự giờ (GBR-04)';

-- 16. Bảng evaluations: 267.122 Lượt chấm từng câu hỏi (Overview 2.2, GBR-04, UC-16, UC-17, UC-18)
-- Đúng mô tả Overview 2.2: "1 dòng = 1 câu hỏi" do 1 người dự (GV1/GV2/GV3) chấm cho 1 buổi dự giờ.
-- Khi 1 người dự nộp phiếu 23 câu -> lưu 23 dòng vào bảng evaluations.
DROP TABLE IF EXISTS `evaluations`;
CREATE TABLE `evaluations` (
  `id` BIGINT NOT NULL AUTO_INCREMENT COMMENT 'Khóa chính tự tăng',
  `inspection_detail_id` BIGINT NOT NULL COMMENT 'Thuộc buổi dự giờ nào (inspection_details.id)',
  `inspector_id` BIGINT NOT NULL COMMENT 'Người dự giờ nào chấm điểm (GV1, GV2 hoặc GV3 - users.id)',
  `question_id` BIGINT NOT NULL COMMENT 'Chấm cho câu hỏi nào (questions.id)',
  `score` INT NOT NULL COMMENT 'Điểm chấm cho câu hỏi này (từ 0 đến 4)',
  `submitted_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT 'Thời điểm nộp phiếu chấm',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_evaluations_detail_inspector_question` (`inspection_detail_id`, `inspector_id`, `question_id`),
  KEY `idx_evaluations_detail_inspector` (`inspection_detail_id`, `inspector_id`),
  KEY `idx_evaluations_question` (`question_id`),
  CONSTRAINT `fk_eval_detail` FOREIGN KEY (`inspection_detail_id`) REFERENCES `inspection_details` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_eval_inspector` FOREIGN KEY (`inspector_id`) REFERENCES `users` (`id`),
  CONSTRAINT `fk_eval_question` FOREIGN KEY (`question_id`) REFERENCES `questions` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
COMMENT='Điểm chấm từng câu hỏi trên phiếu (267.122 dòng thực tế: 1 dòng = 1 câu hỏi)';

-- 17. Bảng notifications: Thông báo hệ thống (UC-07, UC-09, UC-14, UC-15)
DROP TABLE IF EXISTS `notifications`;
CREATE TABLE `notifications` (
  `id` BIGINT NOT NULL AUTO_INCREMENT COMMENT 'Khóa chính tự tăng',
  `user_id` BIGINT NOT NULL COMMENT 'Người nhận thông báo (users.id)',
  `message` VARCHAR(500) DEFAULT NULL COMMENT 'Nội dung thông báo',
  `link` VARCHAR(255) DEFAULT NULL COMMENT 'Đường dẫn điều hướng khi bấm vào thông báo',
  `is_read` TINYINT(1) NOT NULL DEFAULT 0 COMMENT '0 = Chưa đọc; 1 = Đã đọc',
  `created_at` DATETIME DEFAULT CURRENT_TIMESTAMP COMMENT 'Thời điểm tạo thông báo',
  PRIMARY KEY (`id`),
  KEY `idx_notifications_user_read` (`user_id`, `is_read`, `created_at`),
  CONSTRAINT `fk_noti_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
COMMENT='Thông báo chuông cho người dùng toàn hệ thống';


-- =================================================================================
-- KHỐI 3: DỮ LIỆU MẪU KHỞI TẠO TOÀN DỰ ÁN (SEED DATA)
-- =================================================================================

-- 1. 14 Cơ sở đào tạo
INSERT INTO `campuses` (`id`, `code`, `name`, `address`) VALUES
(1, 'dna', 'CĐ FPT Polytechnic Đà Nẵng', '137 Nguyễn Thị Thập, Liên Chiểu, Đà Nẵng'),
(2, 'hn', 'CĐ FPT Polytechnic Hà Nội', 'Trịnh Văn Bô, Nam Từ Liêm, Hà Nội'),
(3, 'hcm', 'CĐ FPT Polytechnic TP.HCM', 'Quang Trung, Gò Vấp, TP.HCM'),
(4, 'ct', 'CĐ FPT Polytechnic Cần Thơ', 'Số 288 Nguyễn Văn Cừ, An Hòa, Cần Thơ'),
(5, 'tn', 'CĐ FPT Polytechnic Tây Nguyên', '300/6 Hà Huy Tập, Buôn Ma Thuột'),
(6, 'hp', 'CĐ FPT Polytechnic Hải Phòng', 'Hải Phòng'),
(7, 'bd', 'CĐ FPT Polytechnic Bình Định', 'Quy Nhơn, Bình Định'),
(8, 'th', 'CĐ FPT Polytechnic Thanh Hóa', 'Thanh Hóa'),
(9, 'qn', 'CĐ FPT Polytechnic Quảng Ninh', 'Quảng Ninh'),
(10, 'dn', 'CĐ FPT Polytechnic Đồng Nai', 'Đồng Nai'),
(11, 'vt', 'CĐ FPT Polytechnic Vũng Tàu', 'Bà Rịa - Vũng Tàu'),
(12, 'nt', 'CĐ FPT Polytechnic Nha Trang', 'Nha Trang, Khánh Hòa'),
(13, 'bdu', 'CĐ FPT Polytechnic Bình Dương', 'Bình Dương'),
(14, 'gl', 'CĐ FPT Polytechnic Gia Lai', 'Pleiku, Gia Lai');

-- 2. 20 Bộ môn toàn cục
INSERT INTO `faculties` (`id`, `code`, `name`) VALUES
(1, 'CNTT', 'Công nghệ thông tin'),
(2, 'CB', 'Cơ bản'),
(3, 'TA', 'Tiếng Anh'),
(4, 'TT', 'Tiếng Trung'),
(5, 'TKDH', 'Thiết kế đồ họa'),
(6, 'QTKD', 'Quản trị kinh doanh'),
(7, 'TMDZ', 'Thương mại điện tử'),
(8, 'UDPM', 'Ứng dụng phần mềm'),
(9, 'DL', 'Du lịch & Khách sạn'),
(10, 'CSD', 'Chăm sóc sắc đẹp'),
(11, 'TDTT', 'Thể dục thể thao'),
(12, 'KT', 'Kế toán'),
(13, 'XLA', 'Xử lý ảnh & Video'),
(14, 'IOT', 'Internet of Things'),
(15, 'MKT', 'Marketing & Truyền thông'),
(16, 'LG', 'Logistics & Chuỗi cung ứng'),
(17, 'TDH', 'Tự động hóa'),
(18, 'CK', 'Cơ khí & Chế tạo'),
(19, 'ATTT', 'An toàn thông tin'),
(20, 'LTDD', 'Lập trình di động');

-- 3. Học kỳ
INSERT INTO `semesters` (`id`, `term`, `year`, `ordinal`, `start_date`, `block1_end`, `block2_start`, `end_date`) VALUES
(1, 'FALL', 2026, 6080, '2026-09-01', '2026-10-25', '2026-10-26', '2026-12-20'),
(2, 'SUMMER', 2026, 6079, '2026-05-02', '2026-06-25', '2026-06-26', '2026-08-25'),
(3, 'SPRING', 2026, 6078, '2026-01-05', '2026-02-28', '2026-03-01', '2026-04-30');

-- 4. Tài khoản người dùng mẫu
INSERT INTO `users` (`id`, `account`, `email`, `full_name`, `staff_code`, `role`, `campus_id`, `faculty_id`, `onboard_semester_id`, `contract_type`, `active`, `head_office`) VALUES
(1, 'loanth', 'loanth@fpt.edu.vn', 'Hoàng Thị Loan', '00246900', 'TBDT', 1, NULL, 3, 'CO_HUU', 1, 0),
(2, 'tuanna', 'tuanna@fpt.edu.vn', 'Nguyễn Anh Tuấn', '00246901', 'TCQLDT', 1, NULL, 3, 'CO_HUU', 1, 0),
(3, 'dungpt', 'dungpt@fpt.edu.vn', 'Phan Tiến Dũng', '00246910', 'CNBM', 1, 1, 3, 'CO_HUU', 1, 0),
(4, 'haidv', 'haidv@fpt.edu.vn', 'Đỗ Văn Hải', '00246911', 'TM', 1, 1, 3, 'CO_HUU', 1, 0),
(5, 'nhungpt4', 'nhungpt4@fpt.edu.vn', 'Phạm Thị Nhung', '00246920', 'CNBM', 1, 2, 3, 'CO_HUU', 1, 0),
(6, 'namnv', 'namnv@fpt.edu.vn', 'Nguyễn Văn Nam', '00246931', 'GV', 1, 1, 3, 'CO_HUU', 1, 0),
(7, 'ho_admin', 'ho_admin@fpt.edu.vn', 'Nguyễn Văn Hùng', '00100001', 'HEAD_OFFICE', 1, NULL, 3, 'CO_HUU', 1, 1),
(8, 'linhdt', 'linhdt@fpt.edu.vn', 'Đặng Thùy Linh', '00246932', 'GV', 1, 1, 1, 'CO_HUU', 1, 0),
(9, 'tunglt', 'tunglt@fpt.edu.vn', 'Lê Thanh Tùng', '00246933', 'GV', 1, 1, 1, 'THINH_GIANG', 1, 0),
(10, 'hah7', 'hah7@fpt.edu.vn', 'Hoàng Anh Huy', '00246934', 'GV', 1, 1, 3, 'CO_HUU', 1, 0),
(11, 'huongnt', 'huongnt@fpt.edu.vn', 'Nguyễn Thị Hương', '00246935', 'GV', 1, 2, 1, 'CO_HUU', 1, 0),
(12, 'minhtv', 'minhtv@fpt.edu.vn', 'Trần Văn Minh', '00388902', 'GV', 3, 1, 3, 'CO_HUU', 1, 0),
(13, 'nhungpt_hn', 'nhungpt_hn@fpt.edu.vn', 'Phạm Thu Nhung', '00112233', 'GV', 2, 2, 3, 'CO_HUU', 1, 0);

-- 5. Cấu hình Bộ môn theo Cơ sở tại Đà Nẵng (campus_faculty)
INSERT INTO `campus_faculty` (`campus_id`, `faculty_id`, `is_active`, `group_key`, `cnbm_id`, `tm_id`) VALUES
(1, 1, 1, 'CNTT', 3, 4),
(1, 5, 1, 'CNTT', 3, NULL),
(1, 2, 1, 'CB', 5, NULL),
(1, 3, 1, 'CB', 5, NULL),
(1, 4, 1, 'CB', 5, NULL),
(1, 6, 1, NULL, NULL, NULL),
(1, 8, 1, NULL, NULL, NULL);

-- 6. Danh mục Môn học
INSERT INTO `subjects` (`id`, `code`, `name`, `faculty_id`, `auto_created`) VALUES
(1, 'COM108', 'Nhập môn lập trình', 1, 0),
(2, 'PRO2113', 'Dự án tốt nghiệp (CNTT)', 1, 0),
(3, 'WEB1013', 'Thiết kế Web với HTML5 & CSS3', 1, 0),
(4, 'MOB1014', 'Lập trình Java 1', 1, 0),
(5, 'ENG101', 'Tiếng Anh 1.1', 3, 0),
(6, 'MAT101', 'Toán rời rạc', 2, 0);

-- 7. Phân công giảng dạy (subject_user)
INSERT INTO `subject_user` (`id`, `class_code`, `subject_id`, `semester_id`, `block`, `teacher_id`, `campus_id`) VALUES
(1, 'WD18301', 1, 1, 1, 6, 1),
(2, 'CP18301', 2, 1, 1, 8, 1),
(3, 'IT18302', 4, 1, 1, 9, 1),
(4, 'IT18303', 3, 1, 1, 10, 1),
(5, 'CB18301', 5, 1, 1, 11, 1),
(6, 'WD17301', 1, 3, 1, 6, 1),
(7, 'IT17303', 3, 3, 1, 10, 1);

-- 8. Các buổi học cụ thể (calendars)
INSERT INTO `calendars` (`teaching_id`, `teacher_id`, `date`, `shift`, `room`, `session_no`) VALUES
(1, 6, '2026-10-20', 2, 'F201', 1),
(1, 6, '2026-10-22', 2, 'F201', 2),
(1, 6, '2026-10-24', 2, 'F201', 3),
(1, 6, '2026-10-25', 2, 'F201', 4),
(2, 8, '2026-10-21', 3, 'F202', 1),
(2, 8, '2026-10-23', 3, 'F202', 2),
(2, 8, '2026-10-25', 3, 'F202', 3),
(3, 9, '2026-10-20', 1, 'L102', 1),
(3, 9, '2026-10-22', 1, 'L102', 2),
(4, 10, '2026-10-21', 4, 'L103', 1),
(4, 10, '2026-10-23', 4, 'L103', 2),
(5, 11, '2026-10-20', 1, 'T301', 1),
(5, 11, '2026-10-22', 1, 'T301', 2);

-- 9. 23 Câu hỏi tiêu chuẩn trên Phiếu đánh giá dự giờ (GBR-04: 23 câu * 4 điểm = 92 điểm)
INSERT INTO `questions` (`id`, `code`, `order_no`, `group_code`, `group_title`, `content`, `max_score`, `is_active`) VALUES
(1, 'c1', 1, 'I', 'Kế hoạch & Chuẩn bị bài giảng', 'Giáo án, bài giảng chuẩn bị đầy đủ, đúng đề cương chi tiết môn học', 4, 1),
(2, 'c2', 2, 'I', 'Kế hoạch & Chuẩn bị bài giảng', 'Chuẩn bị tài liệu học tập, học liệu số và công cụ hỗ trợ giảng dạy', 4, 1),
(3, 'c3', 3, 'I', 'Kế hoạch & Chuẩn bị bài giảng', 'Đúng giờ lên lớp, tác phong chuyên nghiệp, trang phục lịch sự', 4, 1),
(4, 'c4', 4, 'I', 'Kế hoạch & Chuẩn bị bài giảng', 'Quản lý sĩ số lớp học, điểm danh sinh viên đúng quy định', 4, 1),
(5, 'c5', 5, 'II', 'Nội dung & Phương pháp giảng dạy', 'Giới thiệu rõ ràng mục tiêu và nội dung trọng tâm của buổi học', 4, 1),
(6, 'c6', 6, 'II', 'Nội dung & Phương pháp giảng dạy', 'Kiến thức truyền đạt chính xác, cập nhật và có tính thực tiễn cao', 4, 1),
(7, 'c7', 7, 'II', 'Nội dung & Phương pháp giảng dạy', 'Phương pháp giảng dạy phù hợp (thuyết trình, thảo luận, làm mẫu)', 4, 1),
(8, 'c8', 8, 'II', 'Nội dung & Phương pháp giảng dạy', 'Hướng dẫn sinh viên thực hành bài tập/lab cụ thể, rõ ràng', 4, 1),
(9, 'c9', 9, 'II', 'Nội dung & Phương pháp giảng dạy', 'Sử dụng ví dụ thực tế phong phú, gắn liền với doanh nghiệp', 4, 1),
(10, 'c10', 10, 'II', 'Nội dung & Phương pháp giảng dạy', 'Tạo không khí học tập tích cực, thu hút và lôi cuốn người học', 4, 1),
(11, 'c11', 11, 'II', 'Nội dung & Phương pháp giảng dạy', 'Đặt câu hỏi kích thích tư duy và khuyến khích sinh viên phản hồi', 4, 1),
(12, 'c12', 12, 'II', 'Nội dung & Phương pháp giảng dạy', 'Theo dõi, quan sát và hỗ trợ từng nhóm sinh viên kịp thời', 4, 1),
(13, 'c13', 13, 'II', 'Nội dung & Phương pháp giảng dạy', 'Phân bổ thời gian giữa lý thuyết và thực hành hợp lý', 4, 1),
(14, 'c14', 14, 'III', 'Kỹ năng sư phạm & Quản lý lớp học', 'Giọng nói rõ ràng, mạch lạc, truyền cảm, tốc độ phù hợp', 4, 1),
(15, 'c15', 15, 'III', 'Kỹ năng sư phạm & Quản lý lớp học', 'Sử dụng bảng, slide và công cụ trình chiếu khoa học, thẩm mỹ', 4, 1),
(16, 'c16', 16, 'III', 'Kỹ năng sư phạm & Quản lý lớp học', 'Kỹ năng lắng nghe, tôn trọng và giải đáp thắc mắc của sinh viên', 4, 1),
(17, 'c17', 17, 'III', 'Kỹ năng sư phạm & Quản lý lớp học', 'Xử lý linh hoạt và hiệu quả các tình huống phát sinh trong lớp', 4, 1),
(18, 'c18', 18, 'III', 'Kỹ năng sư phạm & Quản lý lớp học', 'Kiểm soát trật tự và kỷ luật lớp học tốt', 4, 1),
(19, 'c19', 19, 'IV', 'Đánh giá & Tổng kết buổi học', 'Kiểm tra mức độ hiểu bài và nắm bắt kiến thức của sinh viên', 4, 1),
(20, 'c20', 20, 'IV', 'Đánh giá & Tổng kết buổi học', 'Đánh giá và nhận xét công tâm kết quả thực hành của sinh viên', 4, 1),
(21, 'c21', 21, 'IV', 'Đánh giá & Tổng kết buổi học', 'Tổng kết và củng cố các nội dung trọng tâm của buổi học', 4, 1),
(22, 'c22', 22, 'IV', 'Đánh giá & Tổng kết buổi học', 'Giao bài tập về nhà và hướng dẫn tự học cho buổi tiếp theo', 4, 1),
(23, 'c23', 23, 'IV', 'Đánh giá & Tổng kết buổi học', 'Nhắc nhở tiến độ hoàn thành Assignment / Dự án môn học', 4, 1);

SET FOREIGN_KEY_CHECKS = 1;
