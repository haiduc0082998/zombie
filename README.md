# After the Fall (tên tạm)

Game sinh tồn zombie góc nhìn thứ nhất, 3D low-poly, làm bằng Godot 4.8 (GDScript). Singleplayer trước, multiplayer sau.

## Chạy game

Mở `project.godot` bằng Godot 4.8 rồi nhấn F5.

| Phím | Hành động |
|---|---|
| W A S D | Di chuyển |
| Shift | Chạy |
| Space | Nhảy |
| Chuột | Nhìn |
| E | Tương tác, nhặt đồ |
| Chuột trái / phải | Bắn / giữ để ngắm |
| R | Nạp đạn |
| 1 | Rút / cất súng |
| Tab | Mở / đóng túi đồ (chuột trái: dùng hoặc cầm súng, chuột phải: bỏ ra) |
| Esc / click chuột | Thả / bắt lại con trỏ |

Khi mở rương: chuột trái chuyển cả ô giữa túi và kho, chuột phải chuyển 1 món.

## Chạy test

```
godot --headless --fixed-fps 60 --path . --script res://tests/smoke_test.gd
godot --headless --fixed-fps 60 --path . --script res://tests/survival_test.gd
godot --headless --fixed-fps 60 --path . --script res://tests/weapon_test.gd
godot --headless --fixed-fps 60 --path . --script res://tests/zombie_test.gd
```

Project phải được mở trong editor ít nhất một lần trước đó, hoặc chạy `godot --headless --path . --import`.

## Tài liệu

- [docs/GDD.md](docs/GDD.md): thiết kế game
- [docs/ROADMAP.md](docs/ROADMAP.md): lộ trình và tiến độ
- [AGENTS.md](AGENTS.md): quy tắc cho AI khi sửa code
