# After the Fall (tên tạm)

Game sinh tồn zombie góc nhìn thứ nhất, 3D low-poly, làm bằng Godot 4.8 (GDScript). Singleplayer trước, multiplayer sau.

## Chạy game

Mở `project.godot` bằng Godot 4.8 rồi nhấn F5.

| Phím | Hành động |
|---|---|
| W A S D | Di chuyển |
| Shift | Chạy (tốn thể lực). Chạy lấy đà húc vào cửa bị kẹt để mở |
| Space | Nhảy; đứng sát tường thấp, mái nhà hay cửa sổ thì leo qua |
| Chuột | Nhìn |
| E | Tương tác, nhặt đồ, đạp cửa bị kẹt, lên / xuống xe |
| Chuột trái / phải | Bắn (giữ để bắn liên thanh với súng trường) / giữ để ngắm |
| F | Nhấn liên tục để gạt zombie khi bị chộp tay cắn |
| G / H | Ném lựu đạn / đổi loại lựu đạn |
| R | Nạp đạn |
| 1 2 3 4 | Rút / cất súng chính 1, súng chính 2, súng lục, dao |
| B | Bảng xây dựng. Khi đang đặt: chuột trái đặt, R xoay, chuột phải thôi |
| J | Bảng Cơ thể: chỉ số, đang bị gì, vì sao và nên làm gì; có nút Khám |
| L | Sổ tay: số đo ở bàn thí nghiệm, chuyện cơ thể đã gặp, điều tự ghi, lời dặn của Maya |
| N | Bảng cộng đồng: xem và giao việc cho thành viên |
| T | Bật / tắt đèn pin |
| M | Mở / đóng bản đồ lớn. Chọn loại dấu rồi nhấn chuột trái để đặt, chuột phải để xóa, lăn để phóng to, kéo để xem chỗ khác. Dấu căn cứ và điểm đến chỉ hướng trên la bàn và bản đồ nhỏ |
| K | Tắt / bật tiếng |
| X | Tháo dỡ công trình đang nhìn, hoàn lại nửa vật liệu |
| C | Dời tủ, kệ, bàn, giường, két... đang nhìn, kể cả công trình đã xây: chuột trái đặt, R xoay, chuột phải thôi. Đồ bên trong đi theo; đồ nằm bên trên thì phải lấy ra trước |
| Tab | Mở / đóng túi đồ (chuột trái: dùng, mặc, tháo; chuột phải: bỏ ra) |
| F5 / F9 | Lưu / tải bản lưu mới nhất |
| F1 | Bảng mã gian lận để thử game |
| F11 | Đổi giữa toàn màn hình và cửa sổ |
| Esc | Bảng tạm dừng: lưu, tải, mức đồ họa, hiện FPS, chơi mới, thoát |

Khi lái xe: W S ga và lùi, A D bẻ lái, Space phanh, V đổi góc nhìn, E xuống xe. Vẫn bắn súng được.

Gắn phụ kiện súng: mở túi (Tab), nhấn chuột trái vào phụ kiện để gắn lên khẩu đang cầm; nhấn vào ô phụ kiện để tháo.

Khi mở rương: chuột trái chuyển cả ô giữa túi và kho, chuột phải chuyển 1 món.

## Máy yếu

Nhấn Esc, bấm "Đồ họa" để đổi mức. Mặc định là Tự động: máy đuối thì tự hạ một mức, dư sức lâu thì thử nâng lại; game nhớ mức đã chọn. Bấm "Hiện FPS" để xem số khung hình mỗi giây.

| Mức | Khung 3D | Bóng nắng | Zombie tối đa |
|---|---|---|---|
| Rất thấp | 540 hàng điểm ảnh | Tắt | Một nửa |
| Thấp | 720 hàng | Gần (20 m) | 65% |
| Vừa | 900 hàng | 32 m | 80% |
| Cao | Theo màn hình | 45 m | Đủ |

Chữ và giao diện luôn nét ở mọi mức. Nên cắm sạc khi chơi, và đóng Godot editor nếu máy chỉ có 8 GB RAM.

## Cách chơi

Bắt đầu với một con dao trong căn hộ rộng ở tầng 4; trên bàn có balo (20 ô), áo dài tay và túi đeo chéo (4 ô). Ngoài hành lang có một cảnh sát zombie: hạ nó để lấy súng lục, hoặc trèo cửa sổ ra ban công rồi buông xuống từng tầng. Trong căn hộ còn có một két sắt khóa mã: nhập 05112012 để lấy khẩu M4A1 vô hạn đạn gắn đủ phụ kiện, khẩu AKM Huyền Thoại nạm vàng (vô hạn đạn, đủ phụ kiện, có laser, không bao giờ gỉ), bánh mì, chai nước và băng gạc dùng mãi không hết. Lục nhà, tủ, xe hỏng để tìm đồ; chốt quân sự, xác xe tăng và nửa chiếc máy bay rơi trong thành phố có súng tốt nhất nhưng zombie lính canh dày. Tháp đồng hồ và tháp phát sóng giúp định hướng.

### Maya

Maya ở sẵn trong căn hộ, đi theo và chỉ dẫn từng bài. Lời cô nói hiện ở dưới màn hình, việc cần làm ở góc phải trên. Nhấn E để nói chuyện, chọn câu bằng phím số hoặc chuột: hỏi thêm, bỏ qua bài, bảo cô đợi, hoặc bảo cô thôi chỉ. Phím E hoặc Space để hiện hết chữ, nhấn lần nữa để đóng.

- Cô bắn yểm trợ, kể cả con cảnh sát ngoài hành lang, nhưng chỉ bắn con đang đuổi hoặc đã tới gần.
- Tối ngày 1 và 2 cô dựng trại ở sân bên hông chung cư, mỗi giờ một ít: rào, cổng, bếp lửa, giường, rương có đồ, thùng hứng mưa, bàn chế tạo, bàn thí nghiệm. Bạn ngủ hay đi xa thì trại vẫn lên. Chỗ nào vướng thì giờ sau làm bù.
- Cô không ở với bạn mãi. Lời dặn của cô còn trong sổ tay (L).

Mỗi lần chơi là một bản đồ khác: các khu phố đổi chỗ cho nhau, tám vùng quanh thành phố đổi chỗ và xoay hướng, đồ lục, cửa kẹt và zombie cũng khác. Một nửa bản đồ là sa mạc, nửa kia là đồng bằng; biển gỗ ở mép vùng cho biết sắp vào đâu.

| Nửa sa mạc | Nửa đồng bằng |
|---|---|
| Khu quân sự: súng và giáp tốt nhất, đông zombie lính nhất | Rừng thông: súng săn, súng bắn tỉa, gỗ |
| Khu công nghiệp: vật liệu, dụng cụ; tháp làm mát là mốc nhìn từ xa | Nông trại: đồ ăn, dụng cụ, xăng; có cối gió |
| Sân bay | Ngoại ô: nhà dân, thức ăn |
| Mỏ đá: kẻ cướp chiếm giữ | Đầm lầy: xóm chài, tàu đắm |

Số bản đồ hiện lên lúc vào game. Muốn chơi lại đúng bản đồ đó: `godot --path . -- map=12345`, hoặc đặt `map_seed` của node City trong `scenes/city/city.tscn`.

Mỗi ô trang bị có nhiều món để chọn. Đồ nặng (giáp nặng, balo quân đội, mũ chống bạo động) chặn đòn hoặc chứa được nhiều hơn nhưng làm chậm bước; đồ nhẹ thì ngược lại.

Tường phá được từng mảng: vách trong nhà dùng dao (rất lâu), rìu hoặc súng; tường gạch ngoài cần rìu hoặc búa tạ. Tiếng đập gọi zombie tới, và con to (brute) cũng biết đập tường.

Trong thành phố còn có: kẻ cướp (đeo khăn đỏ) giữ tiệm súng, ngân hàng và một trại riêng; hạ họ thì lấy được vũ khí họ cầm. Xây giường và rương kho, rồi tìm 5 người sống sót (chấm xanh dương trên bản đồ) để lập căn cứ.

Kẻ địch đi săn theo nhóm. Một con zombie thấy bạn thì những con đứng gần cũng biết; cả bầy tỏa ra vây và chặn đầu, mất dấu thì lùng quanh vài giây rồi mới bỏ đi. Kẻ cướp chia nhau cầm chân và vòng sườn, nấp khi thay đạn hay bị thương; bạn nấp lâu một chỗ thì có thể bị ném lựu đạn (màn hình có báo). Ba boss báo tin cho nhau, xe tăng bắn cả vào chỗ bạn vừa khuất, và BTR húc nếu bạn đứng ngay trước mũi.

Ngày dài 3 phút, đêm 2 phút. Ban đêm zombie nhìn kém hơn nhưng chạy nhanh hơn, và 22 giờ có một bầy kéo tới chỗ bạn, đông dần theo ngày. Bật đèn pin thì trời tối hay sương mù không giấu được bạn nữa. Sương mù (ở nửa sa mạc là bão cát) che mắt zombie, mưa và bão át tiếng động. Radio báo tin lúc 7 giờ; cứ hai ngày một lần, 10 giờ có thùng tiếp tế thả dù, tìm cột khói đỏ hoặc chấm đỏ trên bản đồ.

### Cơ thể

Nhấn J để xem mọi chỉ số, đang bị gì, vì sao và nên làm gì. Rê chuột vào món ăn trong túi để xem nó có gì.

| Chỉ số | Tụt khi | Thiếu thì | Bù bằng |
|---|---|---|---|
| Muối khoáng | Chạy, nóng, uống nhiều nước lã | Sức hồi chậm, rồi chuột rút | Đồ mặn, gói bù khoáng |
| Đạm | Qua từng ngày | Vết thương lâu lành | Đồ hộp, bò khô |
| Vitamin | Qua từng ngày | Đề kháng tụt | Nước cam, viên vitamin |
| Tỉnh táo | Thức lâu, chừng hai ngày là buồn ngủ | Tay run, bắn lệch, mau mệt | Ngủ trên giường (nhấn E); cà phê chỉ đỡ tạm |
| Đề kháng | Ngủ, ăn, uống không đủ | Dễ nhiễm bệnh, bệnh nặng nhanh | Ngủ đủ, ăn đủ chất |

Giữa trưa, nhất là ở sa mạc, mặc đồ dày hoặc chạy nhiều thì bị nóng: tốn nước và muối, chậm lại, nặng hơn là sốc nhiệt và mất máu. Vào bóng râm, uống nước, cởi bớt áo.

Ngủ thì thời gian trôi nhanh, vẫn đói khát, vết thương lành nhanh hơn. Đang có địch gần đó, đang chảy máu, đang run hoặc đêm trăng máu thì không ngủ được; bầy đêm lúc 22 giờ sẽ làm bạn giật mình dậy.

### Nước, đồ ăn, vũ khí và hóa chất

Mỗi món có tình trạng riêng, xem khi rê chuột vào nó trong túi; tên vàng là tạm được, tên đỏ là xấu.

**Nước.** Uống hết nước đóng chai thì giữ lại vỏ. Cầm chai rỗng tới hồ, giếng, đầm, đài phun, máng nước rồi nhấn E, hoặc dựng thùng hứng mưa (B, 4 gỗ và 2 sắt vụn) ngoài trời. Nhấn vào chai nước trong túi để xử lý; mỗi cách chỉ được một phần:

| Cách | Bớt đục | Bớt vi khuẩn | Bớt hóa chất | Cần |
|---|---|---|---|---|
| Để yên vài giờ | Một ít | Không | Không | |
| Lọc | Nhiều | Một phần | Phần lớn | Lõi lọc (chế từ băng gạc và gỗ, được 2) |
| Đun | Không | Hết | Không, còn đặc thêm | Đứng cạnh đống lửa đang cháy |
| Viên khử trùng | Không | Gần hết nếu nước trong, một nửa nếu đục | Không | Viên khử trùng |

Vi khuẩn không nhìn thấy được, nên nước trong chưa chắc đã sạch. Nước quanh xác tàu ở đầm có dầu: phải lọc.

**Đồ ăn.** Bánh mì, nước cam mau hỏng; bim bim, bánh quy, bò khô, sô cô la để được lâu; đồ hộp, mì ly và nước ngọt không hỏng. Trời nóng hay dính mưa thì hỏng nhanh, lạnh thì chậm. Ăn đồ ôi hoặc hỏng thì đau bụng.

**Vũ khí.** Kim loại gỉ dần, dính mưa thì rất nhanh. Dao rìu gỉ đánh yếu đi, súng gỉ quá 25% thì hay kẹt (nhấn R để gỡ). Dầu lau súng bớt gỉ và chống gỉ hai ngày; axit tẩy hết gỉ nhưng sau đó phải tra dầu.

**Hóa chất.** Xem nhãn ⚠. Đừng để chung trên bàn chế tạo chất oxy hóa với axit hay chất dễ cháy: có 5 giây để gỡ ra.

### Bàn thí nghiệm và sổ tay

Maya dựng sẵn một bàn ở trại, hoặc tự xây (B, 5 gỗ và 4 sắt vụn). Nhấn E, chọn mẫu trong túi rồi chọn dụng cụ:

| Dụng cụ | Đo gì | Mẫu |
|---|---|---|
| Kính hiển vi | Số vi khuẩn trong một ô nhìn | Nước, đất, thức ăn |
| Ống so độ đục | Độ đục | Nước tự lấy |
| Giấy thử | Hóa chất; mỗi lần tốn một tờ | Nước, đất, thức ăn |
| Cân và lò sấy | Độ ẩm | Đất |
| Giấy quỳ | Độ chua | Đất |

Đo không làm mất mẫu. Muốn lấy đất thì ra ngoài trời, mở túi và nhấn vào chai rỗng; mỗi vùng đất một khác. Muốn biết một cách xử lý có tác dụng gì thì đo trước, xử lý, rồi đo lại: bảng đặt hai lần đo cạnh nhau.

Sổ tay (L) chép lại số đo và những lần đổ bệnh kèm việc xảy ra trước đó. Sổ không nói tốt hay xấu: bạn tự đánh dấu và tự ghi.

### Bệnh và thuốc

Màn hình chỉ báo **triệu chứng** (sốt, ho, đau bụng...), mà một triệu chứng có thể do nhiều bệnh. Nhấn J rồi chọn **Khám**: xem nhiệt độ, vết thương, hơi thở, bụng và nhớ lại vừa trải qua chuyện gì, rồi tự kết luận và chọn thuốc. Khỏi rồi mới biết đoán đúng hay sai.

| Bệnh | Vì sao | Dấu hiệu | Chữa |
|---|---|---|---|
| Nhiễm khuẩn vết thương | Bị cắn mà để máu tự khô; đôi khi do bị cào | Vết thương đỏ, chừng 3 phút sau thì sưng mủ và sốt; nặng thì mất máu dần | Mới đỏ: cồn sát trùng, hộp cứu thương. Đã sưng: kháng sinh |
| Cảm lạnh | Run vì lạnh gần một phút, hoặc ở gần người đang ho | Ho, sổ mũi, thở êm; ho làm zombie gần đó nghe thấy | Giữ ấm, nghỉ, thuốc cảm |
| Viêm phổi | Đang cảm mà vẫn để lạnh | Ho, khó thở, sốt cao, mất máu dần | Kháng sinh, giữ ấm |
| Nhiễm khuẩn đường ruột | Uống nước bẩn, ăn đồ ôi hỏng; một lúc sau mới đau | Đau bụng, nặng thì đau quặn và sốt; mất nước và muối nhanh | Nước sạch, gói bù khoáng; nặng thì kháng sinh |
| Kích ứng dạ dày | Nước có hóa chất, dùng thuốc sai hoặc quá liều | Buồn nôn, không sốt | Ngừng thuốc, nghỉ |
| Hít phải khói | Đứng trong khói độc | Ho khan, rát họng, không sốt | Ra chỗ thoáng, nghỉ |

- **Thuốc tác dụng từ từ.** Kháng sinh có tác dụng 3 phút, thuốc cảm 2 phút. Bệnh nặng cần hai liều; hết thuốc mà chưa khỏi thì bệnh nặng lại.
- **Quá liều.** Trong người còn hơn một liều mà dùng thêm thì trúng độc. Game cảnh báo trước, nhấn lần nữa mới dùng.
- **Nghỉ, ấm, ăn uống đủ** thì mau khỏi; ngủ là khỏi nhanh nhất.
- Thuốc giảm đau giúp đi lại bình thường và hết ho trong 2 phút, nhưng che bớt sốt nên khám dễ nhầm.
- Có **nhiệt kế** trong túi thì đo được số độ, không có thì chỉ sờ trán.
- Bị cắn thì băng ngay là không sao; bôi cồn lúc đang chảy máu cũng chặn được viêm.

**Cư dân cũng ốm**: bị zombie đánh, ăn đồ ôi, nằm ngoài lạnh, lây từ người ho đứng gần (3 m). Người ốm làm chậm, ốm nặng thì nằm nghỉ, bỏ mặc có thể chết. Nhấn N rồi chọn **Khám** để xem và cho uống thuốc trong túi bạn. Thuốc có trong tủ thuốc, nhà dân, trường học, khu quân sự và trạm buôn; nhiệt kế ở tủ thuốc.

### Trăng máu

Cứ ba đêm một lần (đêm 3, 6, 9...) là trăng máu: trời đỏ, từ 19 giờ một bầy mắt đỏ hung hãn luôn biết chỗ bạn kéo tới, đêm sau đông hơn đêm trước; 6 giờ sáng thì chúng tan biến. Dưới bản đồ nhỏ có đếm ngược. Ngày đầu zombie ít và yếu; sau mỗi đêm trăng máu chúng khỏe, nhanh, đông hơn và có thêm loại đột biến:

| Từ sau trăng máu | Loại | Cách đối phó |
|---|---|---|
| 1 | Phát nổ (bụng cam): áp sát rồi nổ, phá tường và công trình | Bắn từ xa, để nó nổ giữa bầy |
| 1 | Mang độc (xanh lá): đánh trúng thì nhiễm độc, chết thì tỏa khí độc | Mặt nạ phòng độc cản khí; hộp cứu thương giải độc |
| 2 | Phá căn cứ (to, tay đá): tìm công trình bạn xây mà đập | Hạ trước khi nó tới hàng rào |
| 2 | Dùng súng: đứng xa bắn từng loạt | Nấp, hoặc áp sát |
| 3 | Nhảy vồ (gai lưng): nhảy qua hàng rào | Chạy sang bên lúc nó thu mình |
| 3 | Tàng hình: gần như trong suốt, không kêu | Rọi đèn pin |
| 4 | Hồi máu cho bầy (áo choàng tím) | Hạ nó trước |

Dưới 25 máu thì màn hình mờ, nhạt màu, máu loang dần từ mép vào và nghe tiếng tim đập, càng ít máu càng nặng; băng bó hoặc hồi máu là hết.

Đêm và mưa bão làm bạn mất thân nhiệt. Lạnh quá thì run (thể lực hồi chậm, máu không tự hồi), cạn hẳn thì mất máu. Giữ ấm bằng áo khoác, quần dài, giày, vào trong nhà, hoặc dựng đống lửa (B, 3 gỗ) và thêm gỗ cho cháy tiếp; mưa làm lửa ngoài trời mau tàn.

Trạm buôn của The Scavengers nằm gần chỗ bạn bắt đầu (chấm cam trên bản đồ). Bán đồ lục được lấy điểm đổi rồi mua thứ mình cần; hàng mới về lúc 6 giờ sáng. Lúc 9 và 14 giờ radio giao việc nếu bạn đang rảnh, hoặc tới trạm bấm "Xin việc": tìm đồ mang về, dọn sạch một khu, hoặc cứu người bị zombie vây. Chỗ cần tới là hình thoi vàng trên bản đồ. Mỗi việc xong được điểm đổi và 1 uy tín, mỗi uy tín giảm giá 5% (tối đa 25%).

## Mã gian lận

Nhấn F1, bấm nút hoặc gõ mã rồi Enter (rê chuột lên nút để xem mã). Tải lại game thì các công tắc tự tắt. Nên lưu bằng F5 trước khi thử.

| Mã | Tác dụng |
|---|---|
| `batu`, `tanghinh`, `bay`, `nhanh` | Bật / tắt: bất tử, địch không thấy, bay xuyên tường, chạy nhanh gấp 3 |
| `hoi` | Đầy mọi chỉ số, hết bệnh |
| `akm`, `dan`, `thuoc`, `vatlieu` | AKM Huyền Thoại; súng đang cầm thành vô hạn đạn; thuốc và đồ ăn; gỗ và phế liệu |
| `gio`, `sang`, `toi`, `trangmau` | Thêm 1 giờ; tới 7 giờ; tới 19 giờ; tới đêm trăng máu |
| `quang`, `suong`, `mua`, `bao` | Đổi thời tiết |
| `diet`, `dongbang`, `bay30`, `tructhang`, `tiepte` | Diệt địch quanh đây; zombie đứng im; gọi bầy; gọi trực thăng; thả thùng tiếp tế |
| `goi bomber 3` | Thả zombie: tên file trong `scenes/zombies/` và số con |
| `ammo_762 90` | Lấy đồ: tên file trong `resources/items/` và số lượng |
| `nha`, `trai`, `tram`, `ham`, `lab` | Tới chung cư, trại Maya, trạm buôn, hầm, phòng thí nghiệm |
| `quansu`, `sanbay`, `congnghiep`, `moda`, `rung`, `damlay`, `nongtrai`, `ngoaio` | Tới từng vùng |

Game tự lưu lúc 6 giờ sáng, riêng với bản lưu tay bằng F5. Chết thì tải lại được bản lưu mới nhất. File lưu nằm trong thư mục `saves` của dữ liệu game (`%APPDATA%/Godot/app_userdata/`).

Từ ngày thứ 2, lúc 13 hoặc 16 giờ có thể có trực thăng địch bay tới tấn công; nấp trong nhà hoặc bắn rơi nó. Vũ khí chống tăng: AT-4 (bắn một lần), RPG-7, Javelin (giữ ngắm để khóa mục tiêu rồi mới bắn). Lựu đạn có bốn loại: nổ, hơi cay, choáng, molotov.

Khu quân sự là căn cứ có hai xe jeep lái được và ba boss do zombie điều khiển: trực thăng chiến đấu, BTR và T-90A. Đạn thường gần như không xuyên được xe tăng. Hạ được trực thăng địch hay boss nào thì một hòm kỹ thuật văng ra cạnh xác (khói xanh, chấm xanh trên bản đồ): súng bên trong đã lắp phụ kiện và đầy đạn. Hòm của xe tăng có Javelin và PKM, của BTR có RPG-7, AK-103 và SPAS-12, của trực thăng chiến đấu có Barrett M82 và hai ống AT-4, của trực thăng thường có SIG MCX và AT-4; hòm nào cũng có hộp cứu thương và thêm một phần ngẫu nhiên. Cũng ở đó có thang máy xuống Hầm trú ẩn số 3, nơi đặc công zombie canh giữ; chỉ đặc công mới rơi dao CO2, và đội trưởng thì chắc chắn có.

Cuối hành lang Hầm trú ẩn số 3 có thang máy xuống tầng thử nghiệm. Phòng đầu an toàn, có mặt nạ phòng độc, bàn chế tạo và ít vật liệu; các phòng sau ngập khí độc, không đeo mặt nạ thì mất máu. Trong cùng là boss Thể đột biến số 7: khạc khí độc và húc rất mạnh, dụ nó húc vào tường hoặc cột thì nó choáng và ăn đòn nặng gần gấp đôi; còn nửa máu thì nổi điên và gọi thêm zombie. Hạ được thì rơi hòm kỹ thuật có SIG MCX và giáp nặng.

Bàn chế tạo dùng lưới 3 x 3 như Minecraft, dựng được ở bất cứ đâu (B, 4 gỗ). Chuột trái cầm hoặc đặt cả chồng, chuột phải cầm nửa hoặc đặt 1, Shift + chuột trái vào ô kết quả để làm hết một lượt. Bấm công thức ở bên phải thì nguyên liệu tự xếp vào lưới.

Muốn thử nhanh từng hệ thống: mở `scenes/world/test_room.tscn` và nhấn F6.

## Chạy test

```
godot --headless --fixed-fps 60 --path . --script res://tests/smoke_test.gd
godot --headless --fixed-fps 60 --path . --script res://tests/survival_test.gd
godot --headless --fixed-fps 60 --path . --script res://tests/door_test.gd
godot --headless --fixed-fps 60 --path . --script res://tests/melee_test.gd
godot --headless --fixed-fps 60 --path . --script res://tests/grapple_test.gd
godot --headless --fixed-fps 60 --path . --script res://tests/climb_test.gd
godot --headless --fixed-fps 60 --path . --script res://tests/raider_test.gd
godot --headless --fixed-fps 60 --path . --script res://tests/ai_test.gd
godot --headless --fixed-fps 60 --path . --script res://tests/wall_test.gd
godot --headless --fixed-fps 60 --path . --script res://tests/chunk_test.gd
godot --headless --fixed-fps 60 --path . --script res://tests/weapon_test.gd
godot --headless --fixed-fps 60 --path . --script res://tests/attachment_test.gd
godot --headless --fixed-fps 60 --path . --script res://tests/opening_test.gd
godot --headless --fixed-fps 60 --path . --script res://tests/furniture_test.gd
godot --headless --fixed-fps 60 --path . --script res://tests/map_test.gd
godot --headless --fixed-fps 60 --path . --script res://tests/weather_test.gd
godot --headless --fixed-fps 60 --path . --script res://tests/warmth_test.gd
godot --headless --fixed-fps 60 --path . --script res://tests/mission_test.gd
godot --headless --fixed-fps 60 --path . --script res://tests/sound_test.gd
godot --headless --fixed-fps 60 --path . --script res://tests/zombie_test.gd
godot --headless --fixed-fps 60 --path . --script res://tests/equipment_test.gd
godot --headless --fixed-fps 60 --path . --script res://tests/building_test.gd
godot --headless --fixed-fps 60 --path . --script res://tests/zombie_types_test.gd
godot --headless --fixed-fps 60 --path . --script res://tests/illness_test.gd
godot --headless --fixed-fps 60 --path . --script res://tests/body_test.gd
godot --headless --fixed-fps 60 --path . --script res://tests/resource_test.gd
godot --headless --fixed-fps 60 --path . --script res://tests/medicine_test.gd
godot --headless --fixed-fps 60 --path . --script res://tests/science_test.gd
godot --headless --fixed-fps 60 --path . --script res://tests/maya_test.gd
godot --headless --fixed-fps 60 --path . --script res://tests/mutant_test.gd
godot --headless --fixed-fps 60 --path . --script res://tests/look_test.gd
godot --headless --fixed-fps 60 --path . --script res://tests/blood_moon_test.gd
godot --headless --fixed-fps 60 --path . --script res://tests/community_test.gd
godot --headless --fixed-fps 60 --path . --script res://tests/city_test.gd
godot --headless --fixed-fps 60 --path . --script res://tests/wild_test.gd
godot --headless --fixed-fps 60 --path . --script res://tests/war_test.gd
godot --headless --fixed-fps 60 --path . --script res://tests/base_test.gd
godot --headless --fixed-fps 60 --path . --script res://tests/lab_test.gd
godot --headless --fixed-fps 60 --path . --script res://tests/crafting_test.gd
godot --headless --fixed-fps 60 --path . --script res://tests/save_test.gd
godot --headless --fixed-fps 60 --path . --script res://tests/graphics_test.gd
godot --headless --fixed-fps 60 --path . --script res://tests/region_test.gd
godot --headless --fixed-fps 60 --path . --script res://tests/layout_test.gd
```

`region_test` chạy lâu; muốn chạy riêng hoặc song song từng vùng thì thêm tên vùng vào cuối, ví dụ `-- farm swamp`. Các tên: `forest farm airport industry quarry swamp military suburb`.

`layout_test` thử một bản đồ xáo trộn; thêm số để thử bản đồ khác, ví dụ `-- 4242`. Chia ra chạy song song: `-- 4242 links`, `-- 4242 loot`, `-- 4242 spawns`. Các test còn lại dùng bản đồ số 0, đúng như lúc dựng.

Project phải được mở trong editor ít nhất một lần trước đó, hoặc chạy `godot --headless --path . --import`.

## Tài liệu

- [docs/GDD.md](docs/GDD.md): thiết kế game
- [docs/ROADMAP.md](docs/ROADMAP.md): lộ trình và tiến độ
- [AGENTS.md](AGENTS.md): quy tắc cho AI khi sửa code
