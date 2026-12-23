---
name: dich-kr
description: Dịch tiếp, sửa bản dịch, rà soát thuật ngữ, build bộ cài và phát hành bản Việt hóa Kingdom Rush Genesis. Dùng khi game cập nhật, khi cần dịch câu mới, sửa câu cũ, hoặc ra release mới.
---

# Việt hóa Kingdom Rush Genesis

Trả lời người dùng bằng tiếng Việt. Chạy lệnh ở thư mục gốc repo, trong PowerShell 5.1.

## Nguyên tắc

- Đọc `GLOSSARY.md` trước khi dịch. Thuật ngữ mới thì thêm vào đó.
- Không tự mở game, không tự cài vào game khi người dùng chưa bảo.
- Không commit dữ liệu gốc của game (`extracted/`, `en.tsv`, `translate/en/`), `.gitignore` đã chặn.
- Commit, PR, README, release không ghi tên hay dòng attribution của công cụ AI.
- Commit bằng email noreply của GitHub, không để lộ email thật.

## Máy mới hoặc game cập nhật

Cần game đã cài qua Steam, Inno Setup 6, và `gh` nếu muốn phát hành.

1. `main.kra` phải là bản gốc. Nếu đang cài bản Việt hóa, `extract.ps1` sẽ báo lỗi: nhờ người dùng gỡ bản Việt hóa hoặc *Verify integrity of game files*.
2. `.\tools\extract.ps1` (game ở chỗ khác: thêm `-Game "đường dẫn"`). Lệnh in phiên bản game, số câu mới và câu đổi so với `translate/ids.tsv`. Danh sách ở `work\todo.tsv`, cột: `MOI|DOI, KEY, tiếng Anh`.
3. Câu `MOI`: thêm dòng `KEY<TAB>nội dung` vào một file `translate/vi/partNN.tsv`. Câu `DOI`: sửa dòng cũ. Lệnh báo "Khoa khong con trong game" thì xóa dòng đó khỏi `translate/vi`.
4. Dịch xong, chạy `.\tools\extract.ps1 -Accept` để cập nhật `translate/en` và `ids.tsv`. Chạy `-Accept` trước khi dịch sẽ làm mất dấu các câu `DOI`.
5. `.\tools\validate_build.ps1` phải ra `missing: 0  placeholder mismatches: 0`. Rồi `.\tools\review_terms.ps1` và đọc `work\review_terms.txt`.
6. Cập nhật phiên bản trong README và `AppVersion` trong `installer/KRGenesis_VietHoa.iss`.

## Quy tắc dịch

- Giọng sử thi kỳ ảo xen hài hước. Lời thoại giữ cá tính nhân vật, câu đùa thì dịch thoáng cho ra câu đùa.
- Giữ nguyên: KEY, mọi `{...}`, `%d`, `%s`, `\n`. Lệch mã thì câu đó tự quay về tiếng Anh.
- Một tên chỉ có một cách dịch ở mọi chỗ. Thành tựu và mô tả nhắc tên tháp, màn chơi, kẻ địch phải khớp tên gốc.
- Chữ viết hoa toàn bộ (tên màn, kỹ năng, truyện tranh) thì bản dịch cũng viết hoa toàn bộ.
- Cùng chữ tiếng Anh nhưng khác ngữ cảnh thì được dịch khác, ví dụ "Great" là "Rất cao" (chỉ số) và "Rất xa" (tầm bắn).

## Build và phát hành

```powershell
.\build.ps1
```

Ra `dist\KRGenesis_VietHoa_Setup.exe` và `.sha256`. Chỉ phát hành khi người dùng yêu cầu:

```powershell
gh release create vX.Y dist\KRGenesis_VietHoa_Setup.exe dist\KRGenesis_VietHoa_Setup.exe.sha256 --title "vX.Y – Kingdom Rush Genesis <phiên bản>" --notes-file <file ghi chú có SHA-256>
```

## Kiến thức kỹ thuật

- Game chạy trên LÖVE, `main.kra` là file zip khoảng 1,5 GB. Chữ ở `_assets/kr6-desktop/strings/en.lua`: bản gốc là bytecode LuaJIT (`LjStrings.cs` đọc được), bản Việt là Lua dạng chữ, game nhận cả hai.
- Bộ cài thay font gốc bằng Segoe UI của Windows vì font gốc thiếu dấu. Danh sách tên font nằm trong `[Files]` của file `.iss`.
- `KraPatcher` vá thẳng vào `main.kra` và lưu `_viethoa\main.kra.vietbak` để gỡ. Kiểm tra file sau khi vá: `.\tools\verify_kra.ps1 -Kra <main.kra>`.
- File `.ps1` và `.iss` có tiếng Việt phải lưu UTF-8 **có BOM**; TSV là UTF-8 **không BOM**.

Prompt mẫu cho người dùng: [prompts.md](prompts.md).
