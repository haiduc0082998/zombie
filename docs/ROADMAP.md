# Lộ trình

Làm lần lượt. Xong và chơi thử ổn một giai đoạn mới sang giai đoạn sau.

## 1. Prototype (xong)
- [x] Project Godot, renderer Compatibility
- [x] Di chuyển, chạy, nhảy
- [x] Camera góc nhìn thứ nhất
- [x] Tương tác: cửa, ngăn kéo, công tắc đèn
- [x] Căn phòng mẫu
- [x] Người làm game chơi thử, chỉnh tốc độ và độ nhạy chuột

## 2. Sinh tồn (xong)
- [x] Đói, khát, sức khỏe
- [x] Inventory
- [x] Nhặt vật phẩm
- [x] Nước và thực phẩm
- [x] Rương kho dạng lưới ô có icon (làm sớm theo yêu cầu)
- [x] Súng lục, đạn, bia tập bắn (làm sớm theo yêu cầu)
- [x] Bảng trang bị: 2 súng chính, súng lục, dao, mũ, giáp, áo chiến thuật, balo (làm sớm theo yêu cầu)
- [x] Thể lực: chạy và tông cửa kẹt (làm sớm theo yêu cầu)
- [x] Animation: nhún khi đi, hạ súng khi chạy, húc và đạp cửa kẹt, chém dao, bổ rìu, dáng chạy và đòn đánh của zombie
- [ ] Chỉnh tốc độ đói/khát/thể lực nếu cần

## 3. Zombie (chờ chơi thử)
- [x] AI cơ bản: lang thang, đuổi, tìm kiếm, tấn công
- [x] Phát hiện người chơi bằng mắt và tai
- [x] Di chuyển và đuổi theo
- [x] Tương tác với cửa và vật cản: đi vòng, phá cửa
- [x] Zombie chộp tay cắn: gạt ra bằng F, bị cắn thì chảy máu, băng gạc cầm máu
- [ ] Người làm game chơi thử, chỉnh độ khó

## 4. Xây dựng (chờ chơi thử)
- [x] Đặt, xoay, tháo dỡ công trình
- [x] Hàng rào, cổng, rương kho, máy phát điện, đèn
- [x] Quản lý tài nguyên: gỗ, sắt vụn, xăng; dùng chung vật liệu trong rương gần
- [ ] Người làm game chơi thử, chỉnh giá vật liệu và độ bền

## 5. Cộng đồng (chờ chơi thử)
- [x] NPC: 5 người sống sót, mỗi người có điều kiện gia nhập riêng
- [x] Phân công công việc: gỗ, sắt vụn, đồ ăn, canh gác, nghỉ
- [x] Dân số theo số giường, nhu cầu ăn, tinh thần
- [x] Zombie tấn công thành viên: bỏ chạy, bị thương, chết; người canh gác bắn trả
- [x] Quan hệ giữa các thành viên: thân, ghét, ảnh hưởng tinh thần
- [ ] Người làm game chơi thử, chỉnh sát thương và tốc độ thân/ghét

## 6. Thế giới
- [x] Thành phố 25 khu phố, đồ lục theo loại địa điểm (làm sớm theo yêu cầu)
- [x] 5 loại zombie, chỉ thả quanh người chơi (làm sớm theo yêu cầu)
- [x] Leo tường, trèo mái, chui cửa sổ; ngã cao thì đau
- [x] Khởi đầu trong căn hộ tầng 4, cảnh sát zombie giữ súng ngoài cửa
- [x] Căn hộ khởi đầu rộng gấp đôi, có sẵn balo, áo dài tay và túi đeo chéo; thêm ô trang bị áo và túi đeo chéo
- [x] Phe cướp (The Raiders): trại riêng, tiệm súng, ngân hàng; chết thì rơi vũ khí
- [x] Cao ốc, công viên, ngân hàng, tiệm súng, tạp hóa
- [x] Chia thế giới thành ô 34 x 34 m, chỉ giữ ô quanh người chơi; ô cất đi vẫn nhớ mọi thay đổi
- [x] Phá tường từng mảng, búa tạ, brute đập tường, đường đi tính lại qua lỗ mới
- [x] Dấu vết chiến tranh: xe tăng, xe buýt, hố bom, nửa máy bay rơi, zombie lính
- [x] Dây điện, đèn giao thông, cây cỏ, biển quảng cáo, tháp đồng hồ, tháp phát sóng; chỉnh ánh sáng
- [x] 6 súng mới, tối đa 28 zombie quanh người chơi
- [x] Rừng thông 170 x 170 m phía bắc: chòi canh, nhà thợ săn, hồ, trại cắm, xưởng cưa, bãi đá
- [x] Nông trại 170 x 170 m phía đông: nhà nông dân, kho thóc, ruộng lúa mì và ngô, đồng cỏ, nhà kính, cối gió, vườn cây, bãi máy
- [x] Bản đồ đủ 510 x 510 m, 225 ô, thêm 6 vùng: sân bay (tây), khu quân sự (tây nam), khu công nghiệp (nam), ngoại ô (đông nam), mỏ đá do kẻ cướp chiếm (tây bắc), đầm lầy (đông bắc)
- [x] Mỗi lần chơi một bản đồ: khu phố đổi chỗ, 8 vùng ngoài đổi chỗ và xoay; đường vành đai nối các vùng; chơi lại được theo số bản đồ
- [x] Nửa sa mạc (xương rồng, sa thạch, cồn cát) và nửa đồng bằng (cỏ, hoa, rừng, đầm); thành phố phủ cát hoặc cỏ theo từng nửa
- [x] Thêm 24 món mặc và 8 vũ khí, mỗi ô trang bị có nhiều lựa chọn đánh đổi giữa giáp, số ô, tốc độ đi và nạp đạn
- [x] Tối đa 50 zombie quanh người chơi, gấp đôi số điểm thả, hồi lại sau 180 giây; con ở xa chạy thưa nhịp
- [x] Két khóa mã trong căn hộ khởi đầu, bên trong là M4A1 vô hạn đạn
- [x] Phụ kiện súng: ống ngắm, đầu nòng, tay cầm, băng đạn; ngắm qua vòng kính
- [x] AWM, M700, Barrett M82, P90, mỗi khẩu một loại đạn riêng
- [x] Tủ, thùng, ngăn kéo, cốp xe, rương kho có cánh hoặc nắp mở ra
- [x] Súng, đồ vật và nhân vật gộp thành một mesh để giảm lượt vẽ
- [ ] Người làm game chơi thử 8 vùng ngoài, chỉnh số zombie, đồ lục và độ rậm của cây
- [x] The Scavengers: trạm buôn đổi đồ, uy tín, ba loại nhiệm vụ (tìm đồ, dọn khu, cứu người)
- [x] Âm thanh tự tổng hợp: súng, zombie, bước chân, cửa, tường, giao diện, mưa, gió, sấm, lửa
- [ ] Người làm game nghe thử, chỉnh độ lớn từng tiếng
- [ ] Các phe còn lại
- [x] Ngày đêm (3 phút / 2 phút), sương mù, bão cát, mưa, bão; ảnh hưởng tới mắt, tai và tốc độ zombie; đèn pin
- [x] Sự kiện: bầy zombie ban đêm, thùng tiếp tế thả dù, radio buổi sáng
- [x] Trăng máu mỗi ba đêm: bầy hung hãn tan biến lúc trời sáng, sau đó zombie mạnh lên và có 7 loại đột biến (nổ, độc, phá căn cứ, dùng súng, nhảy vồ, tàng hình, hồi máu)
- [x] Zombie và đột biến dùng mô hình trong `models/` (có xương, 25 động tác); người và cây cối dựng bằng khối nhiều mặt thay cho hộp
- [x] Viêm, nhiễm trùng, cảm lạnh, viêm phổi; cồn sát trùng, kháng sinh, thuốc cảm, thuốc giảm đau
- [ ] Người làm game chơi thử bệnh tật, chỉnh nhịp nặng lên và độ hiếm của thuốc
- [x] Nhà có gạch lộ, tôn gỉ, ván, ngói, khung cửa, kính vỡ, ban công, mái dốc; xe hỏng và jeep dựng lại bằng khối vát, bánh tròn
- [x] Đồ đạc trong nhà dựng lại: tủ, bếp, tủ lạnh, kệ hàng, giường, ghế dài, bàn ghế, quầy, ghế nhà thờ, ghế chờ; vân gỗ, vải, thép sơn
- [x] Hình xe của boss (T-90, BTR, trực thăng) dựng lại: xích, giáp phản ứng nổ, lưới thép, buồng lái, thùng rốc két
- [x] AI làm lại: zombie báo bầy, vây nhiều phía, chặn đầu, lùng quanh chỗ mất dấu; kẻ cướp nấp, vòng sườn, băng bó, bắn áp chế, ném lựu đạn; boss báo tin cho nhau, chọn chỗ bắn, rút lui thả khói, BTR húc, trực thăng né và bổ nhào
- [ ] Người làm game chơi thử AI mới, chỉnh độ khó của bầy zombie và nhóm kẻ cướp
- [ ] Người làm game chơi thử trăng máu, chỉnh nhịp ba đêm, cỡ bầy và tỉ lệ đột biến
- [ ] Người làm game chơi thử, chỉnh độ dài ngày đêm, độ tối và cỡ bầy
- [x] Trời lạnh và thân nhiệt: đồ mặc giữ ấm, trú trong nhà, đống lửa đốt gỗ
- [x] Két khởi đầu thêm bánh mì, nước, băng gạc vô hạn; M4A1 gắn sẵn đủ phụ kiện
- [x] Đồ ăn vặt, nước có ga và nước tăng lực hồi thể lực; 6 súng mới, AT-4, RPG-7, Javelin, 4 loại lựu đạn, dao CO2
- [x] Trực thăng địch thỉnh thoảng tới tấn công
- [x] Căn cứ quân sự: hầm trú ẩn có đặc công zombie, xe jeep lái được, 3 boss (trực thăng, BTR, T-90A)
- [x] Trực thăng địch và boss bị hạ thì rơi ra hòm kỹ thuật
- [x] Bản đồ lớn (M) với dấu căn cứ, điểm đến, có đồ, nguy hiểm
- [x] Dời tủ, bàn, giường, két để lấy chỗ xây căn cứ
- [x] Màn hình: máu loang khi sắp chết, máu văng khi trúng đòn, khói và lửa riêng
- [x] Tầng thử nghiệm dưới hầm trú ẩn: khí độc, mặt nạ phòng độc, boss Thể đột biến số 7
- [x] Bàn chế tạo lưới 3 x 3, 15 công thức, sổ công thức tự xếp
- [ ] Người làm game chơi thử tầng thử nghiệm, chỉnh máu boss và giá công thức
- [ ] Tách bàn ghế gắn liền ở các nhà khác thành đồ rời như căn hộ của người chơi
- [ ] Người làm game chơi thử căn cứ, chỉnh độ khó của boss và đặc công

## 7. Sinh tồn khoa học (đang làm: xong 7.1, 7.2, 7.3, 7.4)
Cơ thể, tài nguyên và môi trường tác động qua lại: quan sát, thử nghiệm, hiểu quy luật, quyết định, chịu hậu quả. Zombie không còn là mối nguy duy nhất.

Nguyên tắc: mỗi hệ thống một module nhỏ, tính bằng `advance(delta)` như `Illness` để test không cần cảnh; mở rộng `SurvivalStats`, `Illness`, `WorldClock`, `Community` chứ không viết lại; bản lưu cũ vẫn tải được; làm và test xong từng bước mới sang bước sau.

### 7.1 Sinh lý học
Mỗi mảng một module trong `scripts/survival/`, `SurvivalStats` cho chúng chạy và nối với nhau; test: `body_test`.
- [x] Tách khát (`Hydration`), thân nhiệt (`BodyHeat`), đói (`Nutrition`) khỏi `SurvivalStats`; tên cũ vẫn dùng được
- [x] Nước và muối khoáng: ra mồ hôi khi chạy hoặc nóng; chỉ uống nước lã thì thiếu muối, chuột rút; thêm gói bù khoáng
- [x] Thân nhiệt hai phía: giữa trưa sa mạc mặc ấm hoặc chạy thì nóng, kiệt sức, sốc nhiệt; bóng râm và nước làm mát
- [x] Dinh dưỡng: năng lượng, đạm, vitamin; ăn mãi một món thì thiếu chất; thêm viên vitamin
- [x] Giấc ngủ (`Rest`, `Sleep`): nhấn E vào giường, thời gian trôi nhanh, có địch, trăng máu, lạnh hay đói khát thì tỉnh; thiếu ngủ thì tay run
- [x] Đề kháng (`Immunity`): đi theo giấc ngủ, đạm, vitamin, no và nước; quyết định dễ mắc bệnh và bệnh nặng nhanh hay chậm
- [x] Bảng Cơ thể (J) và thông báo nói rõ bị gì, vì sao, nên làm gì (`BodyReport`)
- [ ] Chơi thử vài ngày liền để chỉnh tốc độ buồn ngủ, nóng và thiếu chất

### 7.2 Hóa học tài nguyên
- [x] Chất lượng đi theo từng món khi cất, chia chồng, đổi, lưu và tải
- [x] Nước: độ đục, vi khuẩn, hóa chất; lấy ở hồ, giếng, đầm, đài phun, hứng mưa; lắng, lọc, đun, khử trùng mỗi cách chỉ xử lý một phần
- [x] Thực phẩm: tươi, ôi, hỏng; chậm lại khi lạnh, khô hoặc đóng hộp
- [x] Kim loại: gỉ khi ẩm, lau dầu thì chậm lại; dao cùn đi, súng kẹt đạn
- [x] Hóa chất: tính chất và phản ứng ở mức luật chơi, có cảnh báo nguy hiểm
- [ ] Chơi thử để chỉnh tốc độ ôi, gỉ và lượng lõi lọc, viên khử trùng lục được

### 7.3 Y học
Luật bệnh ở `Illness`, sổ tay ở `Diagnosis`, khám ở `Examination`, lây ở `Contagion`; test: `medicine_test`, `illness_test`.
- [x] Tách nguyên nhân với triệu chứng: sốt, ho, đau bụng có thể do nhiều bệnh; thêm hít khói và kích ứng dạ dày
- [x] Bệnh đường ruột từ nước bẩn và đồ ăn hỏng
- [x] Thuốc đúng bệnh mới có tác dụng, có giới hạn liều; nghỉ, ấm, ăn đủ thì nhanh khỏi
- [x] Khám: đo nhiệt độ (nhiệt kế), xem vết thương, nhớ lại đã ăn uống gì, rồi người chơi tự kết luận; khỏi mới biết đúng sai
- [x] Thành viên cộng đồng cũng mắc bệnh, lây nhau, ốm nặng thì nghỉ việc; khám và cho thuốc từ bảng cộng đồng
- [ ] Chơi thử để chỉnh tốc độ khỏi bệnh, độ hiếm của kháng sinh và mức lây trong căn cứ

### 7.4 Phòng thí nghiệm
Mẫu và dụng cụ trong `scripts/lab/`, test: `science_test`. Maya trong `scripts/story/`, test: `maya_test`.
- [x] Bàn thí nghiệm, lấy mẫu nước, đất, thực phẩm
- [x] Xem và đo mẫu, so sánh trước và sau khi xử lý
- [x] Sổ tay ghi điều đã quan sát, không ghi sẵn đáp án
- [x] Maya hướng dẫn từng bài bằng hội thoại chữ, bắn yểm trợ, dựng trại trong hai đêm đầu, mất trong đêm trăng máu thứ hai
- [ ] Chơi thử để chỉnh nhịp các bài của Maya, sức bắn của Maya và lượng giấy thử lục được

### 7.5 Môi trường và chuỗi nhân quả
- [ ] Mưa, nắng nóng, bão cát đổi chất lượng và lượng nước
- [ ] Sức khỏe cư dân ảnh hưởng việc làm ở căn cứ; rác và xác gần căn cứ làm bẩn nguồn nước
- [ ] Test chuỗi nhiều ngày: cùng số bản đồ và cùng việc làm thì ra cùng kết quả
- [x] Mức đồ họa tự chỉnh theo máy (`Graphics`), zombie xa và khuất tính thưa nhịp; test: `graphics_test`
- [ ] Cân bằng, đo hiệu năng trên máy 8 GB RAM

### Xong giai đoạn khi
- [ ] Từng hệ thống có test riêng, có test tích hợp, kết quả tái hiện được
- [ ] Mọi thay đổi chỉ số đều cho người chơi biết lý do; hiểu được cơ chế mà không cần đọc tài liệu ngoài

## 8. Nội dung hoàn chỉnh
- [ ] Ending
- [x] Lưu và tải game: F5, F9, tự lưu mỗi sáng, bảng tạm dừng
- [ ] Cân bằng gameplay

## 9. Multiplayer và phát hành
- [ ] Co-op, đồng bộ NPC và thế giới, kiểm thử mạng
- [ ] Tối ưu, đóng gói Windows, chuẩn bị Steam
