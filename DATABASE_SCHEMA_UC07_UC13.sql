-- =================================================================================
-- HỆ THỐNG QUẢN LÝ DỰ GIỜ (QLDG) - TRƯỜNG CAO ĐẲNG FPT POLYTECHNIC
-- FILE SQL: DATABASE_SCHEMA_UC07_UC13.sql
-- PHẠM VI: PHIÊN BẢN DÀNH RIÊNG CHO PHÂN HỆ UC-07 -> UC-13 (NHÓM 2)
-- HỆ QUẢN TRỊ CSDL: MySQL 8.0+ (InnoDB, utf8mb4_unicode_ci)
-- LƯU Ý: Tương thích 100% với tầng JPA Entity của Backend hiện tại
-- =================================================================================

SET NAMES utf8mb4;
SET FOREIGN_KEY_CHECKS = 0;

CREATE DATABASE IF NOT EXISTS `qldg_uc07_uc13`
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

USE `qldg_uc07_uc13`;

-- =================================================================================
-- PHẦN 1: CÁC BẢNG DỮ LIỆU NỀN TIÊN QUYẾT (PREREQUISITE MASTER TABLES)
-- Phục vụ tính phạm vi my_faculties() (GBR-01, GBR-02), định danh lịch dạy & kỳ học
-- =================================================================================

-- 1. Bảng campuses: Danh mục 14 cơ sở đào tạo
DROP TABLE IF EXISTS `campuses`;
CREATE TABLE `campuses` (
  `id` BIGINT NOT NULL AUTO_INCREMENT COMMENT 'Khóa chính tự tăng',
  `code` VARCHAR(20) NOT NULL COMMENT 'Mã cơ sở viết thường (dna, hn, hcm, ct, tn...)',
  `name` VARCHAR(255) NOT NULL COMMENT 'Tên đầy đủ của cơ sở đào tạo',
  `address` VARCHAR(255) DEFAULT NULL COMMENT 'Địa chỉ cơ sở',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_campuses_code` (`code`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
COMMENT='Danh mục 14 cơ sở đào tạo FPT Polytechnic';

-- 2. Bảng faculties: Danh mục 20 bộ môn TOÀN CỤC (GBR-01: Không có cột campus_id)
DROP TABLE IF EXISTS `faculties`;
CREATE TABLE `faculties` (
  `id` BIGINT NOT NULL AUTO_INCREMENT COMMENT 'Khóa chính tự tăng',
  `code` VARCHAR(20) NOT NULL COMMENT 'Mã bộ môn toàn cục (CNTT, CB, TA, TT, TKDH...)',
  `name` VARCHAR(255) NOT NULL COMMENT 'Tên bộ môn',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_faculties_code` (`code`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
COMMENT='Danh mục 20 bộ môn toàn cục dùng chung cho cả 14 cơ sở (không gắn campus_id)';

-- 3. Bảng semesters: Kỳ học và mốc thời gian 2 Block (UC-04, UC-07, UC-10)
DROP TABLE IF EXISTS `semesters`;
CREATE TABLE `semesters` (
  `id` BIGINT NOT NULL AUTO_INCREMENT COMMENT 'Khóa chính tự tăng',
  `term` VARCHAR(10) NOT NULL COMMENT 'Học kỳ: SPRING | SUMMER | FALL',
  `year` INT NOT NULL COMMENT 'Năm học (VD: 2026)',
  `ordinal` INT NOT NULL COMMENT 'Số thứ tự kỳ liên tục = year*3 + (SPRING:0, SUMMER:1, FALL:2) để tính khoảng cách nghỉ 6 kỳ',
  `start_date` DATE DEFAULT NULL COMMENT 'Ngày bắt đầu Kỳ (= Ngày bắt đầu Block 1)',
  `block1_end` DATE DEFAULT NULL COMMENT 'Ngày kết thúc Block 1',
  `block2_start` DATE DEFAULT NULL COMMENT 'Ngày bắt đầu Block 2',
  `end_date` DATE DEFAULT NULL COMMENT 'Ngày kết thúc Kỳ (= Ngày kết thúc Block 2)',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_semesters_term_year` (`term`, `year`),
  KEY `idx_semesters_ordinal` (`ordinal`),
  KEY `idx_semesters_dates` (`start_date`, `end_date`),
  CONSTRAINT `chk_semesters_term` CHECK (`term` IN ('SPRING', 'SUMMER', 'FALL')),
  CONSTRAINT `chk_semesters_block_dates` CHECK (
    `start_date` IS NULL OR (
      `start_date` < `block1_end` AND
      `block1_end` < `block2_start` AND
      `block2_start` < `end_date`
    )
  )
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
COMMENT='Kỳ học và mốc thời gian 2 Block phục vụ nhận diện lịch dạy và thuật toán phân loại lớp';

-- 4. Bảng users: Tài khoản người dùng (Định danh = email + campus_id)
DROP TABLE IF EXISTS `users`;
CREATE TABLE `users` (
  `id` BIGINT NOT NULL AUTO_INCREMENT COMMENT 'Khóa chính tự tăng',
  `account` VARCHAR(50) NOT NULL COMMENT 'Tài khoản giảng viên/nhân sự (VD: dungpt, namnv)',
  `email` VARCHAR(255) NOT NULL COMMENT 'Email đăng nhập Google OAuth2 (@fpt.edu.vn)',
  `full_name` VARCHAR(255) DEFAULT NULL COMMENT 'Họ và tên đầy đủ',
  `staff_code` VARCHAR(20) DEFAULT NULL COMMENT 'Mã nhân viên lưu dạng chuỗi giữ số 0 ở đầu (VD: 00246900)',
  `role` VARCHAR(20) NOT NULL COMMENT 'Vai trò: HEAD_OFFICE | TBDT | TCQLDT | TP.DT | CNBM | TM | GV',
  `campus_id` BIGINT NOT NULL COMMENT 'Cơ sở làm việc của dòng tài khoản này',
  `faculty_id` BIGINT DEFAULT NULL COMMENT 'Bộ môn biên chế trên hồ sơ (lưu ý: thống kê chỉ tiêu không đếm theo cột này)',
  `active` BIT(1) NOT NULL DEFAULT b'1' COMMENT 'Trạng thái hoạt động (1 = Active, 0 = Inactive)',
  `head_office` BIT(1) NOT NULL DEFAULT b'0' COMMENT 'Cờ Super Admin gắn theo email trên mọi cơ sở',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_users_email_campus` (`email`, `campus_id`),
  KEY `idx_users_campus_account` (`campus_id`, `account`),
  KEY `idx_users_campus_faculty` (`campus_id`, `faculty_id`),
  KEY `idx_users_search` (`active`, `account`, `full_name`),
  CONSTRAINT `fk_users_campus` FOREIGN KEY (`campus_id`) REFERENCES `campuses` (`id`),
  CONSTRAINT `fk_users_faculty` FOREIGN KEY (`faculty_id`) REFERENCES `faculties` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
COMMENT='Tài khoản nhân sự/giảng viên (1 người dạy ở nhiều cơ sở có nhiều dòng cùng email)';

-- 5. Bảng campus_faculty: Cấu hình Bộ môn theo Cơ sở & Gộp nhóm quản lý (GBR-01, GBR-02)
DROP TABLE IF EXISTS `campus_faculty`;
CREATE TABLE `campus_faculty` (
  `id` BIGINT NOT NULL AUTO_INCREMENT COMMENT 'Khóa chính tự tăng',
  `campus_id` BIGINT NOT NULL COMMENT 'Cơ sở đào tạo',
  `faculty_id` BIGINT NOT NULL COMMENT 'Bộ môn toàn cục',
  `is_active` BIT(1) DEFAULT b'1' COMMENT '1 = Cơ sở có đào tạo bộ môn này; 0 = Ẩn khỏi mọi màn hình của cơ sở',
  `group_key` VARCHAR(30) DEFAULT NULL COMMENT 'Mã nhóm quản lý tại cơ sở (VD: CNTT gồm CNTT+TKDH; CB gồm CB+TA+TT)',
  `cnbm_id` BIGINT DEFAULT NULL COMMENT 'Chủ nhiệm bộ môn phụ trách cả nhóm group_key',
  `tm_id` BIGINT DEFAULT NULL COMMENT 'Trưởng môn phụ trách riêng bộ môn con này',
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
COMMENT='Bảng nối Cơ sở - Bộ môn quyết định phạm vi my_faculties() theo is_active và group_key';

-- 6. Bảng subjects: Danh mục Môn học (740 môn - UC-08, UC-09)
DROP TABLE IF EXISTS `subjects`;
CREATE TABLE `subjects` (
  `id` BIGINT NOT NULL AUTO_INCREMENT COMMENT 'Khóa chính tự tăng',
  `code` VARCHAR(20) NOT NULL COMMENT 'Mã môn học (VD: COM108, COM1081, PRO2113 - bản cập nhật tính là môn riêng)',
  `name` VARCHAR(255) NOT NULL COMMENT 'Tên môn học (hoặc [Chưa đặt tên - Mã môn] khi tự sinh từ import)',
  `faculty_id` BIGINT NOT NULL COMMENT 'Bộ môn sở hữu môn học - quyết định lớp thuộc kế hoạch của bộ môn nào',
  `auto_created` BIT(1) NOT NULL DEFAULT b'0' COMMENT '1 = Do tiến trình import tự tạo, chờ TC&QLĐT đặt tên chính thức',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_subjects_code` (`code`),
  KEY `idx_subjects_faculty` (`faculty_id`),
  CONSTRAINT `fk_subjects_faculty` FOREIGN KEY (`faculty_id`) REFERENCES `faculties` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
COMMENT='Danh mục môn học gắn với bộ môn sở hữu';

-- =================================================================================
-- PHẦN 2: KHỐI IMPORT LỊCH DẠY, ĐỐI SOÁT & LỊCH GIẢNG DẠY (UC-07, UC-08)
-- =================================================================================

-- 7. Bảng subject_user (Teaching): Phân công giảng dạy (85.405 dòng thực tế)
DROP TABLE IF EXISTS `subject_user`;
CREATE TABLE `subject_user` (
  `id` BIGINT NOT NULL AUTO_INCREMENT COMMENT 'Khóa chính tự tăng (teaching_id)',
  `class_code` VARCHAR(30) NOT NULL COMMENT 'Mã lớp học phần (VD: WD18301, CP18301)',
  `subject_id` BIGINT NOT NULL COMMENT 'Môn học giảng dạy',
  `semester_id` BIGINT NOT NULL COMMENT 'Kỳ học của phân công',
  `block` INT NOT NULL COMMENT 'Block 1 hoặc Block 2',
  `teacher_id` BIGINT NOT NULL COMMENT 'Giảng viên đứng lớp',
  `campus_id` BIGINT NOT NULL COMMENT 'Cơ sở của lớp học phần',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_subject_user_teaching` (`class_code`, `subject_id`, `semester_id`, `block`, `teacher_id`),
  KEY `idx_su_campus_sem_block` (`campus_id`, `semester_id`, `block`),
  KEY `idx_su_teacher_subject` (`teacher_id`, `subject_id`, `semester_id`),
  KEY `idx_su_subject` (`subject_id`),
  CONSTRAINT `chk_subject_user_block` CHECK (`block` IN (1, 2)),
  CONSTRAINT `fk_su_subject` FOREIGN KEY (`subject_id`) REFERENCES `subjects` (`id`),
  CONSTRAINT `fk_su_semester` FOREIGN KEY (`semester_id`) REFERENCES `semesters` (`id`),
  CONSTRAINT `fk_su_teacher` FOREIGN KEY (`teacher_id`) REFERENCES `users` (`id`),
  CONSTRAINT `fk_su_campus` FOREIGN KEY (`campus_id`) REFERENCES `campuses` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
COMMENT='Phân công giảng dạy (Teaching): 1 dòng = 1 lớp + 1 môn + 1 kỳ + 1 block + 1 giảng viên';

-- 8. Bảng calendars: Buổi học cụ thể của phân công (1.424.006 dòng thực tế)
-- Lưu ý: Không dùng xóa mềm (soft delete) trên bảng này vì Unique Index của MySQL
-- vẫn chặn các dòng đã xóa mềm. Hoán đổi lịch xử lý qua bước trung gian Temp Swap (1970-01-01).
DROP TABLE IF EXISTS `calendars`;
CREATE TABLE `calendars` (
  `id` BIGINT NOT NULL AUTO_INCREMENT COMMENT 'Khóa chính tự tăng',
  `teaching_id` BIGINT NOT NULL COMMENT 'Thuộc phân công giảng dạy (subject_user.id)',
  `teacher_id` BIGINT NOT NULL COMMENT 'Giảng viên dạy buổi học',
  `date` DATE NOT NULL COMMENT 'Ngày học kiểu DATE (không có giờ); 1970-01-01 dùng làm ngày trung gian Temp Swap',
  `shift` INT NOT NULL COMMENT 'Ca học: 1..6 là ca học thật; >=7 là ca tự học online; 99 là ca tạm Temp Swap',
  `room` VARCHAR(30) NOT NULL COMMENT 'Phòng học (VD: F201, L102)',
  `session_no` INT DEFAULT NULL COMMENT 'Số thứ tự buổi học trong phân công - danh tính ổn định của buổi học',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_calendars_unique_session` (`teaching_id`, `teacher_id`, `date`, `shift`, `room`),
  KEY `idx_calendars_teaching_session_no` (`teaching_id`, `session_no`),
  KEY `idx_calendars_teaching_date_shift` (`teaching_id`, `date`, `shift`),
  KEY `idx_calendars_valid_shift` (`teaching_id`, `shift`, `date`),
  CONSTRAINT `fk_calendars_teaching` FOREIGN KEY (`teaching_id`) REFERENCES `subject_user` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_calendars_teacher` FOREIGN KEY (`teacher_id`) REFERENCES `users` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
COMMENT='Các buổi học cụ thể của phân công giảng dạy (chỉ lấy shift 1..6 khi lập kế hoạch dự giờ)';

-- 9. Bảng queue_tasks: Hàng đợi xử lý bất đồng bộ khi Import file Excel lịch dạy (UC-07)
DROP TABLE IF EXISTS `queue_tasks`;
CREATE TABLE `queue_tasks` (
  `id` BIGINT NOT NULL AUTO_INCREMENT COMMENT 'Khóa chính tự tăng (job_id)',
  `file_name` VARCHAR(255) DEFAULT NULL COMMENT 'Tên file Excel tải lên',
  `stored_path` VARCHAR(500) DEFAULT NULL COMMENT 'Đường dẫn lưu file tạm trên máy chủ',
  `file_size` BIGINT NOT NULL DEFAULT 0 COMMENT 'Kích thước file (bytes)',
  `campus_id` BIGINT NOT NULL COMMENT 'Cơ sở thực hiện import',
  `uploader_id` BIGINT NOT NULL COMMENT 'Tài khoản TC&QLĐT / TBĐT tải file lên',
  `status` VARCHAR(20) DEFAULT 'PENDING' COMMENT 'PENDING | PROCESSING | DONE | DONE_WITH_ERRORS | FAILED',
  `total_rows` INT NOT NULL DEFAULT 0 COMMENT 'Tổng số dòng dữ liệu đọc được',
  `inserted` INT NOT NULL DEFAULT 0 COMMENT 'Số buổi học thêm mới (INSERTED)',
  `updated` INT NOT NULL DEFAULT 0 COMMENT 'Số buổi học cập nhật phòng/ngày/hoán đổi (UPDATED_ROOM, UPDATED_TIME, SWAPPED)',
  `skipped` INT NOT NULL DEFAULT 0 COMMENT 'Số buổi học trùng hoàn toàn được bỏ qua (SKIPPED)',
  `errors` INT NOT NULL DEFAULT 0 COMMENT 'Số dòng lỗi (ERROR)',
  `progress` INT NOT NULL DEFAULT 0 COMMENT 'Tiến độ xử lý (0..100%)',
  `message` VARCHAR(500) DEFAULT NULL COMMENT 'Thông điệp tổng kết kết quả xử lý',
  `created_at` DATETIME(6) DEFAULT CURRENT_TIMESTAMP(6) COMMENT 'Thời điểm đưa vào hàng đợi',
  `finished_at` DATETIME(6) DEFAULT NULL COMMENT 'Thời điểm hoàn tất xử lý nền',
  PRIMARY KEY (`id`),
  KEY `idx_queue_tasks_campus_created` (`campus_id`, `created_at` DESC),
  KEY `idx_queue_tasks_status` (`status`),
  CONSTRAINT `fk_qt_campus` FOREIGN KEY (`campus_id`) REFERENCES `campuses` (`id`),
  CONSTRAINT `fk_qt_uploader` FOREIGN KEY (`uploader_id`) REFERENCES `users` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
COMMENT='Hàng đợi tiến trình nền job:import-calendars (UC-07)';

-- 10. Bảng import_rows: Nhật ký đối soát chi tiết từng dòng trong file Import (UC-08)
DROP TABLE IF EXISTS `import_rows`;
CREATE TABLE `import_rows` (
  `id` BIGINT NOT NULL AUTO_INCREMENT COMMENT 'Khóa chính tự tăng',
  `job_id` BIGINT NOT NULL COMMENT 'Thuộc lần import (queue_tasks.id)',
  `row_no` INT NOT NULL COMMENT 'Số thứ tự dòng trong file Excel',
  `class_code` VARCHAR(255) DEFAULT NULL COMMENT 'Mã lớp đọc từ file',
  `subject_code` VARCHAR(255) DEFAULT NULL COMMENT 'Mã môn đọc từ file',
  `teacher_account` VARCHAR(255) DEFAULT NULL COMMENT 'Tài khoản GV đọc từ file',
  `session_no` INT DEFAULT NULL COMMENT 'Số thứ tự buổi học đọc từ file',
  `result` VARCHAR(20) DEFAULT NULL COMMENT 'Kết quả: INSERTED | SKIPPED | UPDATED_ROOM | UPDATED_TIME | SWAPPED | ERROR',
  `old_value` VARCHAR(255) DEFAULT NULL COMMENT 'Giá trị cũ trước khi đối soát',
  `new_value` VARCHAR(255) DEFAULT NULL COMMENT 'Giá trị mới sau khi đối soát',
  `message` VARCHAR(500) DEFAULT NULL COMMENT 'Diễn giải chi tiết hoặc nguyên nhân lỗi',
  PRIMARY KEY (`id`),
  KEY `idx_import_rows_job_result` (`job_id`, `result`),
  CONSTRAINT `fk_ir_job` FOREIGN KEY (`job_id`) REFERENCES `queue_tasks` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
COMMENT='Chi tiết kết quả đối soát từng dòng lịch dạy của một lần import (UC-08)';

-- 11. Bảng new_subject_alerts: Cảnh báo phát hiện mã môn học mới khi Import (UC-08 / SRS UC-09)
DROP TABLE IF EXISTS `new_subject_alerts`;
CREATE TABLE `new_subject_alerts` (
  `id` BIGINT NOT NULL AUTO_INCREMENT COMMENT 'Khóa chính tự tăng',
  `job_id` BIGINT NOT NULL COMMENT 'Thuộc lần import (queue_tasks.id)',
  `subject_id` BIGINT NOT NULL COMMENT 'Môn học mới vừa được hệ thống tự động khởi tạo',
  `kind` VARCHAR(20) DEFAULT NULL COMMENT 'Phân loại: UPDATE_VERSION (bản cập nhật VD COM1081 từ COM108) | NEW (mới hoàn toàn)',
  `base_code` VARCHAR(255) DEFAULT NULL COMMENT 'Mã môn gốc nếu là UPDATE_VERSION (VD: COM108)',
  `class_count` INT NOT NULL DEFAULT 0 COMMENT 'Số lớp học phần sử dụng mã môn mới này trong file import',
  PRIMARY KEY (`id`),
  KEY `idx_nsa_job` (`job_id`),
  CONSTRAINT `fk_nsa_job` FOREIGN KEY (`job_id`) REFERENCES `queue_tasks` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_nsa_subject` FOREIGN KEY (`subject_id`) REFERENCES `subjects` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
COMMENT='Danh sách cảnh báo mã môn mới phát hiện trong quá trình import lịch dạy';

-- =================================================================================
-- PHẦN 3: KHỐI LẬP, ĐIỀU PHỐI CHÉO & PHÊ DUYỆT KẾ HOẠCH DỰ GIỜ (UC-09 -> UC-13)
-- =================================================================================

-- 12. Bảng inspections: Kế hoạch dự giờ chính thức & đột xuất (1.622 kế hoạch thực tế)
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
  `unscheduled` BIT(1) NOT NULL DEFAULT b'0' COMMENT '0 = Kế hoạch chính thức; 1 = Kế hoạch đột xuất (mã đuôi -DX)',
  `last_note` VARCHAR(1000) DEFAULT NULL COMMENT 'Ghi chú phản hồi gần nhất của TBĐT khi yêu cầu sửa hoặc từ chối',
  `created_at` DATETIME(6) DEFAULT CURRENT_TIMESTAMP(6) COMMENT 'Thời điểm tạo kế hoạch',
  `submitted_at` DATETIME(6) DEFAULT NULL COMMENT 'Thời điểm gửi trình duyệt TBĐT',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_inspections_code` (`code`),
  KEY `idx_inspections_filter` (`campus_id`, `semester_id`, `block`, `faculty_id`, `status`),
  CONSTRAINT `chk_inspections_block` CHECK (`block` IN (1, 2)),
  CONSTRAINT `chk_inspections_status` CHECK (`status` IN ('DRAFT', 'SUBMITTED', 'APPROVED', 'REJECTED_NEED_EDIT', 'CANCELLED')),
  CONSTRAINT `fk_insp_campus` FOREIGN KEY (`campus_id`) REFERENCES `campuses` (`id`),
  CONSTRAINT `fk_insp_faculty` FOREIGN KEY (`faculty_id`) REFERENCES `faculties` (`id`),
  CONSTRAINT `fk_insp_semester` FOREIGN KEY (`semester_id`) REFERENCES `semesters` (`id`),
  CONSTRAINT `fk_insp_creator` FOREIGN KEY (`creator_id`) REFERENCES `users` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
COMMENT='Kế hoạch dự giờ chính thức và đột xuất (-DX)';

-- 13. Bảng inspection_details: Chi tiết từng buổi dự giờ trong kế hoạch (6.253 buổi thực tế)
DROP TABLE IF EXISTS `inspection_details`;
CREATE TABLE `inspection_details` (
  `id` BIGINT NOT NULL AUTO_INCREMENT COMMENT 'Khóa chính tự tăng',
  `inspection_id` BIGINT NOT NULL COMMENT 'Thuộc kế hoạch dự giờ (inspections.id)',
  `teaching_id` BIGINT NOT NULL COMMENT 'Lớp học phần được dự giờ (subject_user.id)',
  `planned_date` DATE DEFAULT NULL COMMENT 'Ngày dự kiến dự giờ (chọn từ buổi học thật ca 1..6)',
  `shift` INT DEFAULT NULL COMMENT 'Ca dự kiến dự giờ (1..6)',
  `inspector1_id` BIGINT DEFAULT NULL COMMENT 'Giảng viên dự giờ 1 (bắt buộc khi gửi duyệt - hỗ trợ dự giờ chéo bộ môn/cơ sở)',
  `inspector2_id` BIGINT DEFAULT NULL COMMENT 'Giảng viên dự giờ 2 (bắt buộc khi gửi duyệt - hỗ trợ dự giờ chéo bộ môn/cơ sở)',
  `inspector3_id` BIGINT DEFAULT NULL COMMENT 'Giảng viên dự giờ 3 (tùy chọn)',
  `reason` VARCHAR(500) DEFAULT NULL COMMENT 'Lý do dự giờ (bắt buộc nhập đối với kế hoạch đột xuất -DX)',
  PRIMARY KEY (`id`),
  KEY `idx_id_inspection` (`inspection_id`),
  KEY `idx_id_teaching` (`teaching_id`),
  KEY `idx_id_inspectors` (`inspector1_id`, `inspector2_id`, `inspector3_id`),
  CONSTRAINT `chk_id_distinct_inspectors` CHECK (
    (`inspector1_id` IS NULL OR `inspector2_id` IS NULL OR `inspector1_id` <> `inspector2_id`) AND
    (`inspector1_id` IS NULL OR `inspector3_id` IS NULL OR `inspector1_id` <> `inspector3_id`) AND
    (`inspector2_id` IS NULL OR `inspector3_id` IS NULL OR `inspector2_id` <> `inspector3_id`)
  ),
  CONSTRAINT `fk_id_inspection` FOREIGN KEY (`inspection_id`) REFERENCES `inspections` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_id_teaching` FOREIGN KEY (`teaching_id`) REFERENCES `subject_user` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_id_inspector1` FOREIGN KEY (`inspector1_id`) REFERENCES `users` (`id`),
  CONSTRAINT `fk_id_inspector2` FOREIGN KEY (`inspector2_id`) REFERENCES `users` (`id`),
  CONSTRAINT `fk_id_inspector3` FOREIGN KEY (`inspector3_id`) REFERENCES `users` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
COMMENT='Chi tiết phân công buổi dự giờ và người dự GV1, GV2, GV3 (UC-10, UC-11, UC-12)';

-- 14. Bảng inspection_histories: Dòng thời gian lịch sử phê duyệt kế hoạch (UC-13 / SRS UC-14)
DROP TABLE IF EXISTS `inspection_histories`;
CREATE TABLE `inspection_histories` (
  `id` BIGINT NOT NULL AUTO_INCREMENT COMMENT 'Khóa chính tự tăng',
  `inspection_id` BIGINT NOT NULL COMMENT 'Thuộc kế hoạch dự giờ (inspections.id)',
  `action` VARCHAR(25) DEFAULT NULL COMMENT 'Hành động: CREATED | SAVED | SUBMITTED | APPROVED | REJECTED_NEED_EDIT | CANCELLED',
  `note` VARCHAR(1000) DEFAULT NULL COMMENT 'Ghi chú kèm theo thao tác trình duyệt / yêu cầu sửa / từ chối',
  `actor_id` BIGINT NOT NULL COMMENT 'Người thực hiện thao tác',
  `created_at` DATETIME(6) DEFAULT CURRENT_TIMESTAMP(6) COMMENT 'Thời điểm thực hiện',
  PRIMARY KEY (`id`),
  KEY `idx_ih_inspection_created` (`inspection_id`, `created_at` DESC),
  CONSTRAINT `fk_ih_inspection` FOREIGN KEY (`inspection_id`) REFERENCES `inspections` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_ih_actor` FOREIGN KEY (`actor_id`) REFERENCES `users` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
COMMENT='Lịch sử luồng trình duyệt kế hoạch dự giờ (UC-13)';

-- 15. Bảng notifications: Thông báo hệ thống trên biểu tượng chuông
DROP TABLE IF EXISTS `notifications`;
CREATE TABLE `notifications` (
  `id` BIGINT NOT NULL AUTO_INCREMENT COMMENT 'Khóa chính tự tăng',
  `user_id` BIGINT NOT NULL COMMENT 'Người nhận thông báo',
  `message` VARCHAR(500) DEFAULT NULL COMMENT 'Nội dung thông báo',
  `link` VARCHAR(255) DEFAULT NULL COMMENT 'Đường dẫn điều hướng khi bấm vào thông báo',
  `is_read` BIT(1) DEFAULT b'0' COMMENT '0 = Chưa đọc; 1 = Đã đọc',
  `created_at` DATETIME(6) DEFAULT CURRENT_TIMESTAMP(6) COMMENT 'Thời gian tạo thông báo',
  PRIMARY KEY (`id`),
  KEY `idx_notifications_user_read` (`user_id`, `is_read`, `created_at` DESC),
  CONSTRAINT `fk_noti_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
COMMENT='Thông báo kết quả import, môn học mới và trạng thái duyệt kế hoạch';

-- =================================================================================
-- PHẦN 4: DỮ LIỆU MẪU KHỞI TẠO (SEED DATA CHUẨN THEO TÀI LIỆU & KỊCH BẢN TEST)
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

-- 3. Học kỳ (Fall 2026 = 6080, Summer 2026 = 6079, Spring 2026 = 6078)
INSERT INTO `semesters` (`id`, `term`, `year`, `ordinal`, `start_date`, `block1_end`, `block2_start`, `end_date`) VALUES
(1, 'FALL', 2026, 6080, '2026-09-01', '2026-10-25', '2026-10-26', '2026-12-20'),
(2, 'SUMMER', 2026, 6079, '2026-05-02', '2026-06-25', '2026-06-26', '2026-08-25'),
(3, 'SPRING', 2026, 6078, '2026-01-05', '2026-02-28', '2026-03-01', '2026-04-30');

-- 4. Người dùng mẫu (13 tài khoản phục vụ đầy đủ các vai trò và dự giờ chéo)
INSERT INTO `users` (`id`, `account`, `email`, `full_name`, `staff_code`, `role`, `campus_id`, `faculty_id`, `active`, `head_office`) VALUES
(1, 'loanth', 'loanth@fpt.edu.vn', 'Hoàng Thị Loan', '00246900', 'TBDT', 1, NULL, b'1', b'0'),
(2, 'tuanna', 'tuanna@fpt.edu.vn', 'Nguyễn Anh Tuấn', '00246901', 'TCQLDT', 1, NULL, b'1', b'0'),
(3, 'dungpt', 'dungpt@fpt.edu.vn', 'Phan Tiến Dũng', '00246910', 'CNBM', 1, 1, b'1', b'0'),
(4, 'haidv', 'haidv@fpt.edu.vn', 'Đỗ Văn Hải', '00246911', 'TM', 1, 1, b'1', b'0'),
(5, 'nhungpt4', 'nhungpt4@fpt.edu.vn', 'Phạm Thị Nhung', '00246920', 'CNBM', 1, 2, b'1', b'0'),
(6, 'namnv', 'namnv@fpt.edu.vn', 'Nguyễn Văn Nam', '00246931', 'GV', 1, 1, b'1', b'0'),
(7, 'ho_admin', 'ho_admin@fpt.edu.vn', 'Nguyễn Văn Hùng', '00100001', 'HEAD_OFFICE', 1, NULL, b'1', b'1'),
(8, 'linhdt', 'linhdt@fpt.edu.vn', 'Đặng Thùy Linh', '00246932', 'GV', 1, 1, b'1', b'0'),
(9, 'tunglt', 'tunglt@fpt.edu.vn', 'Lê Thanh Tùng', '00246933', 'GV', 1, 1, b'1', b'0'),
(10, 'hah7', 'hah7@fpt.edu.vn', 'Hoàng Anh Huy', '00246934', 'GV', 1, 1, b'1', b'0'),
(11, 'huongnt', 'huongnt@fpt.edu.vn', 'Nguyễn Thị Hương', '00246935', 'GV', 1, 2, b'1', b'0'),
(12, 'minhtv', 'minhtv@fpt.edu.vn', 'Trần Văn Minh', '00388902', 'GV', 3, 1, b'1', b'0'),
(13, 'nhungpt_hn', 'nhungpt_hn@fpt.edu.vn', 'Phạm Thu Nhung', '00112233', 'GV', 2, 2, b'1', b'0');

-- 5. Cấu hình Bộ môn tại Đà Nẵng (campus_faculty)
-- Nhóm CNTT (gồm CNTT + TKDH do dungpt làm CNBM; haidv làm TM riêng môn CNTT)
-- Nhóm CB (gồm CB + TA + TT do nhungpt4 làm CNBM)
INSERT INTO `campus_faculty` (`campus_id`, `faculty_id`, `is_active`, `group_key`, `cnbm_id`, `tm_id`) VALUES
(1, 1, b'1', 'CNTT', 3, 4),
(1, 5, b'1', 'CNTT', 3, NULL),
(1, 2, b'1', 'CB', 5, NULL),
(1, 3, b'1', 'CB', 5, NULL),
(1, 4, b'1', 'CB', 5, NULL),
(1, 6, b'1', NULL, NULL, NULL),
(1, 8, b'1', NULL, NULL, NULL);

-- 6. Danh mục Môn học
INSERT INTO `subjects` (`id`, `code`, `name`, `faculty_id`, `auto_created`) VALUES
(1, 'COM108', 'Nhập môn lập trình', 1, b'0'),
(2, 'PRO2113', 'Dự án tốt nghiệp (CNTT)', 1, b'0'),
(3, 'WEB1013', 'Thiết kế Web với HTML5 & CSS3', 1, b'0'),
(4, 'MOB1014', 'Lập trình Java 1', 1, b'0'),
(5, 'ENG101', 'Tiếng Anh 1.1', 3, b'0'),
(6, 'MAT101', 'Toán rời rạc', 2, b'0');

-- 7. Phân công giảng dạy (subject_user) & Lịch sử giảng dạy kỳ trước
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

SET FOREIGN_KEY_CHECKS = 1;
