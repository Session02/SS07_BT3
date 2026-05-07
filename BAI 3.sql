CREATE DATABASE ss07_bt3;
USE ss07_bt3;

-- 1. Bảo vệ quan điểm: Tại sao NOT EXISTS lại chiến thắng?
-- Cơ chế "Short-circuit" (Dừng sớm) của EXISTS
-- Đây là vũ khí bí mật giúp NOT EXISTS vượt trội về hiệu năng:

-- Với EXISTS: Ngay khi SQL tìm thấy ít nhất một bản ghi thỏa mãn điều kiện trong bảng Payments, nó sẽ lập tức dừng việc tìm kiếm cho học viên đó và trả về kết quả TRUE. Nó không quan tâm bảng Payments còn bao nhiêu dòng trùng khớp phía sau.

-- Với NOT EXISTS: Tương tự, nếu tìm thấy một dòng trong Payments, nó biết ngay học viên này không thuộc diện "ngủ đông" và ngắt sớm quá trình quét để chuyển sang học viên tiếp theo.

-- So sánh trực diện với NOT IN
-- Xử lý giá trị NULL (Rủi ro lớn nhất): Nếu trong cột được subquery của NOT IN có chứa dù chỉ một giá trị NULL, toàn bộ câu lệnh sẽ trả về kết quả rỗng (Empty set). SQL phải quét toàn bộ danh sách để chắc chắn không có NULL trước khi so sánh.

-- Cách vận hành: NOT IN thường yêu cầu hệ thống phải xây dựng toàn bộ danh sách kết quả từ bảng con (Subquery) vào bộ nhớ tạm trước khi bắt đầu so sánh với bảng chính. Với 5 triệu học viên, việc này cực kỳ ngốn tài nguyên.

-- Chi phí quét: NOT EXISTS tận dụng cực tốt Index. Nếu bạn có Index trên cột student_id của bảng Payments, việc kiểm tra sự tồn tại diễn ra gần như tức thì (O(log n)), thay vì phải duyệt qua một danh sách giá trị dài dằng dặc.

-- 2. Thực thi: SQL với Correlated Subquery
-- Để lấy ra danh sách Email của các "học viên ngủ đông" trong năm 2024, chúng ta sẽ viết như sau:

SELECT 
    s.email
FROM 
    Students AS s
WHERE NOT EXISTS (
    -- Truy vấn lồng tương quan (Correlated Subquery)
    -- Kiểm tra xem học viên s có bất kỳ giao dịch nào trong năm 2024 không
    SELECT 1 
    FROM Payments AS p 
    WHERE p.student_id = s.id 
      AND p.payment_date >= '2024-01-01' 
      AND p.payment_date <= '2024-12-31'
);

-- Giải thích kỹ thuật:
-- SELECT 1: Trong EXISTS, chúng ta không cần lấy dữ liệu cụ thể (SELECT * hay SELECT id), chỉ cần trả về một giá trị hằng số (như số 1) để thông báo cho hệ thống rằng "có tồn tại dòng này". Điều này giúp tiết kiệm băng thông bộ nhớ.

-- p.student_id = s.id: Đây là điểm mấu chốt của Truy vấn lồng tương quan. Mỗi dòng của bảng Students sẽ được đưa vào subquery để "ướm" thử. Nhờ có cơ chế dừng sớm, SQL sẽ chạy rất nhanh.

-- Hiệu năng: Để câu lệnh này đạt tốc độ tối đa trên 5 triệu học viên, hãy đảm bảo bảng Payments đã được đánh Composite Index trên cụm cột (student_id, payment_date).