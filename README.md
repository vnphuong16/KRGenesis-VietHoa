# Kingdom Rush Genesis – Việt hóa

Bản dịch tiếng Việt cho **Kingdom Rush 6: Genesis TD** (Steam, Windows): đủ 2.964 câu, kèm font hiển thị đủ dấu.

| Bản Việt hóa | Phiên bản game | Steam build |
|---|---|---|
| v1.0 | 3.00.018 | 27301008 |

## Cài đặt

1. Tải `KRGenesis_VietHoa_Setup.exe` ở mục **Releases**.
2. **Tắt game**, chạy bộ cài. Thư mục mặc định là thư mục Steam, có thể chọn lại.
3. Mở game, chọn ngôn ngữ **English** là thấy tiếng Việt.

Bộ cài chưa có chữ ký số nên Windows SmartScreen có thể cảnh báo. Kiểm tra file tải về bằng SHA-256 ghi trong trang release:

```powershell
Get-FileHash .\KRGenesis_VietHoa_Setup.exe -Algorithm SHA256
```

**Gỡ:** Settings > Apps > Installed apps > "Kingdom Rush Genesis - Việt Hóa". `main.kra` sẽ được trả về bản gốc.

**Khi Steam cập nhật game:** chạy lại bộ cài. Câu mới của bản cập nhật chỉ có tiếng Việt khi có bản Việt hóa mới.

## Bộ cài thay đổi gì

- Ghi bảng chữ tiếng Việt và font vào `main.kra`, sao lưu phần gốc vào `<game>\_viethoa`.
- Font lấy từ Segoe UI có sẵn trên máy người cài. Bộ cài không kèm file font.

Đã biết:

- Font tiếng Hàn và Phồn thể bị thay, nên hai ngôn ngữ này lỗi chữ khi đang cài bản Việt hóa.
- Font mới có kích thước khác font gốc, vài chỗ chữ có thể hơi lệch hoặc tràn.

## Cấu trúc

| Đường dẫn | Nội dung |
|---|---|
| `translate/vi/` | Bản dịch, mỗi dòng `KEY<TAB>nội dung` |
| `translate/ids.tsv` | Chỉ mục câu, dùng để phát hiện câu bị đổi khi game cập nhật |
| `GLOSSARY.md` | Bảng thuật ngữ |
| `tools/` | Công cụ trích chữ, kiểm tra, vá `main.kra` |
| `installer/` | Kịch bản Inno Setup |
| `build.ps1` | Build toàn bộ |

Dữ liệu gốc và chữ tiếng Anh của game không nằm trong repo; lệnh `extract.ps1` lấy từ bản game trên máy bạn.

## Tự build

Cần Windows, game đã cài (bản gốc, chưa Việt hóa) và [Inno Setup 6](https://jrsoftware.org/isdl.php).

```powershell
.\tools\extract.ps1      # lấy chữ tiếng Anh từ game (game ở chỗ khác: thêm -Game "đường dẫn"), liệt kê câu chưa dịch
.\build.ps1              # kiểm tra, build, đóng gói vào dist\ kèm SHA-256
```

`extract.ps1` ghi câu mới và câu bị đổi vào `work\todo.tsv`. Dịch xong, chạy lại với `-Accept` để ghi nhận.

Khi sửa bản dịch, giữ nguyên KEY, `{...}`, `%d`, `%s` và `\n`. Câu nào lệch các mã này sẽ tự quay về tiếng Anh.

## Lưu ý

Dự án của người hâm mộ, không liên quan đến Ironhide Game Studio. Kingdom Rush và nội dung game thuộc về Ironhide Game Studio. Bản này sửa file game, bạn tự chịu trách nhiệm khi sử dụng.
