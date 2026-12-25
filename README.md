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
| E | Tương tác |
| Esc / click chuột | Thả / bắt lại con trỏ |

## Chạy test

```
godot --headless --fixed-fps 60 --path . --script res://tests/smoke_test.gd
```

Project phải được mở trong editor ít nhất một lần trước đó, hoặc chạy `godot --headless --path . --import`.

## Tài liệu

- [docs/GDD.md](docs/GDD.md): thiết kế game
- [docs/ROADMAP.md](docs/ROADMAP.md): lộ trình và tiến độ
- [AGENTS.md](AGENTS.md): quy tắc cho AI khi sửa code
