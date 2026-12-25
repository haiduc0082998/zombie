# After the Fall – Game Design Document

## 1. Tổng quan
- **Thể loại:** sinh tồn, xây dựng căn cứ, quản lý cộng đồng, khám phá, mô phỏng nhẹ.
- **Góc nhìn:** 3D low-poly, góc nhìn thứ nhất. Isometric là phương án đã cân nhắc, không làm song song.
- **Chế độ:** singleplayer trước, multiplayer sau.
- **Mục tiêu người chơi:** sống sót càng lâu càng tốt, xây căn cứ vững chắc và quyết định tương lai của cộng đồng.
- **Bản sắc:** kiến thức Sinh – Hóa là công cụ để sống sót.

## 2. Hệ thống gameplay

### A. Sinh tồn
| Chỉ số | Chức năng |
|---|---|
| Health | Tình trạng sức khỏe |
| Hunger | Mức độ đói |
| Thirst | Mức độ khát |
| Stamina | Khả năng vận động |
| Temperature | Nhiệt độ cơ thể |
| Infection | Tình trạng nhiễm bệnh |
| Fatigue | Mức độ mệt mỏi |

Các chỉ số ảnh hưởng lẫn nhau: thiếu nước làm giảm hiệu suất vận động, thời tiết lạnh làm tăng nhu cầu giữ ấm.

### B. Nước và thực phẩm
- Nước đóng chai, đồ hộp, nước mưa, nguồn nước trong công trình, hệ thống lọc.
- Thực phẩm có hạn sử dụng và tình trạng bảo quản; có thể trồng rau trong căn cứ.
- Nước còn là tài nguyên duy trì dân số, không chỉ để hồi chỉ số.

### C. Y tế
- Tìm thuốc, băng gạc, dụng cụ; phân loại tình trạng sức khỏe; nghiên cứu bệnh dịch.
- Chế tạo vật phẩm y tế, xây phòng khám, tuyển NPC có chuyên môn.
- Công thức thuốc là hư cấu hoặc đơn giản hóa, không phải hướng dẫn điều chế ngoài đời.

### D. Khám phá
- Địa điểm đầu tiên: nhà dân, siêu thị, đồn cảnh sát, phòng khám, gara, kho hàng, trường học.
- Tương tác với tủ, ngăn kéo, thùng chứa, kệ hàng.
- Vật phẩm ngẫu nhiên theo loại địa điểm, mức nguy hiểm và thời gian thế giới.

### E. Căn cứ (hệ thống trọng tâm)
| Công trình | Chức năng |
|---|---|
| Kho | Lưu trữ tài nguyên |
| Phòng ngủ | Phục vụ dân cư |
| Phòng khám | Chăm sóc sức khỏe |
| Máy phát điện | Cung cấp điện |
| Tháp canh | Quan sát xung quanh |
| Vườn | Cung cấp thực phẩm |
| Xưởng chế tạo | Chế tạo và sửa chữa |
| Hệ thống nước | Cung cấp nước |
| Hàng rào | Bảo vệ căn cứ |

Quản lý: dân số, thực phẩm, nước, điện, nhiên liệu, an ninh, tinh thần cộng đồng.

### F. NPC
- Mỗi người có kỹ năng, tính cách, nhu cầu, mức tin tưởng và quan hệ với người khác.
- Giao việc: thu thập, sửa chữa, chăm vườn, quản lý kho, hỗ trợ phòng thủ.
- Không phải ai cũng đồng ý gia nhập.

### G. Phe phái
| Phe | Đặc điểm |
|---|---|
| The Settlers | Cộng đồng dân cư |
| The Remnants | Tàn dư chính quyền |
| The Scavengers | Thương nhân và người thu gom |
| The Raiders | Phe đối địch |
| The Researchers | Nhóm nghiên cứu dịch bệnh |
| The Faithful | Cộng đồng có niềm tin riêng |

Quan hệ thay đổi theo hành động; giúp một phe có thể làm phe đối thủ nghi ngờ.

### H. Thời gian và sự kiện
- Ngày: khám phá, thu thập, xây dựng. Đêm: nguy hiểm tăng.
- Mưa, sương mù, bão, lạnh; sự kiện ngẫu nhiên; thùng tiếp tế theo lịch; radio đưa tin mỗi sáng.
- Thử nghiệm ban đầu: ngày 3 phút, đêm 2 phút.

## 3. Sinh – Hóa trong gameplay
- **Sinh học:** mất nước, điều hòa thân nhiệt, năng lượng, miễn dịch, thiếu ngủ, lây nhiễm trong thế giới game.
- **Hóa học:** tính chất của nước, dung dịch và nồng độ, pH, phân biệt chất, vật liệu và ăn mòn, lọc và xử lý môi trường.
- **Vòng lặp nhiệm vụ:** NPC nêu vấn đề → tìm tài liệu → thử nghiệm mô phỏng → lựa chọn → kết quả theo kiến thức đã vận dụng.
- **Ví dụ:** khu dân cư nghi nguồn nước ô nhiễm; người chơi tìm tài liệu, chọn cách xử lý và kiểm tra kết quả.
- Không trình bày kiến thức như bài kiểm tra.

## 4. Ending
| Ending | Điều kiện (ý tưởng) |
|---|---|
| Evacuation | Tìm được cơ hội sơ tán |
| Independence | Căn cứ tự cung tự cấp |
| New Society | Xây dựng cộng đồng lớn |
| The Truth | Khám phá sự thật về dịch bệnh |
| Alliance | Xây dựng liên minh giữa các phe |
| Last Survivor | Cộng đồng tan rã, người chơi tiếp tục sống sót |
| Endless | Không có kết thúc bắt buộc |

Ending không gắn với số ngày cố định, và người chơi có thể chơi tiếp sau đó. Có thể thêm ending bí mật và New Game+.

## 5. Ràng buộc hiệu năng
- Renderer Compatibility, low-poly, texture vừa phải, hạn chế đèn động và hậu kỳ.
- Chia bản đồ thành khu vực, không tải cả thành phố cùng lúc.
- AI chỉ chạy đầy đủ ở khu vực cần thiết; NPC và zombie ở xa dùng mô phỏng đơn giản.
