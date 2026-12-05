<p align="center">
  <a href="templates/README.md"><img src="docs/img/readme/banner.jpg" alt="ReelsLab: gõ nội dung, chọn 1 mẫu phong cách, AI viết cảnh bằng code và xuất video dọc 9:16" width="100%"></a>
</p>

<p align="center"><a href="README.md">English</a> · <b>Tiếng Việt</b></p>

<p align="center">
  <a href="templates/README.md"><img alt="Xem thư viện 145 mẫu" src="https://img.shields.io/badge/xem_m%E1%BA%ABu-th%C6%B0_vi%E1%BB%87n_%28145%29-ff4f6d?style=for-the-badge"></a>
  <a href="LICENSE"><img alt="MIT" src="https://img.shields.io/badge/license-MIT-a46bff?style=for-the-badge"></a>
  <img alt="Node 22+" src="https://img.shields.io/badge/node-22%2B-3c873a?style=for-the-badge&logo=node.js&logoColor=white">
  <img alt="MCP" src="https://img.shields.io/badge/MCP-s%E1%BA%B5n_s%C3%A0ng-111?style=for-the-badge">
</p>

<p align="center">
  <b>ReelsLab</b> biến một đoạn chữ thành video dọc 1080×1920 theo một trong hơn 100 mẫu phong cách (mỗi tuần thêm mẫu mới).<br>
  Không cắt ghép footage, không kho template kéo thả: AI đọc bản mô tả phong cách rồi <b>viết một cảnh HTML/SVG/WebGL mới</b>, máy render ra MP4 có nhạc, tiếng động và giọng đọc tiếng Việt hoặc tiếng Anh.
</p>

<p align="center">
  <img src="docs/img/readme/demo.webp" alt="6 video dựng bằng ReelsLab: hố đen, mười chất liệu, poster risograph, sa mạc xà cừ, game PS1, vệt sáng phơi sáng" width="100%">
  <br><sub>Hố đen giả định · Mười chất liệu · Poster risograph · Sa mạc xà cừ · Game 3D PS1 · Vệt sáng phơi sáng</sub>
  <br><sub>Mẫu chuyển động mới: <a href="docs/img/styles/145.webp">145 Bảng lật sân ga</a> · <a href="docs/img/styles/146.webp">146 Địa tầng ký ức</a></sub>
</p>

---

## Làm được gì

|  |  |
|---|---|
| 🎬 **Hơn 100 mẫu phong cách** | Faceless, quảng cáo, đa phong cách: shader vũ trụ, 3D low-poly, giấy cắt, pixel 8-bit, risograph, terminal… Mỗi mẫu là một file mô tả bằng chữ (màu, font, bố cục, nhịp theo giây), không kèm video gốc. |
| ✍️ **AI viết cảnh, không ghép template** | Claude viết cảnh mới cho từng nội dung, tự xem ảnh xem thử và sửa. Nút **Viết lại kịch bản** xếp chữ của bạn vào đúng ô của mẫu. |
| 🔊 **Âm thanh trọn gói** | 6 kiểu nhạc nền, ~30 tiếng động gắn theo chuyển động, giọng đọc tiếng Việt (VieNeu) và tiếng Anh (Kokoro), đều chạy trên máy, dự phòng edge-tts; chuẩn −14 LUFS. Đổi nhạc/giọng không phải dựng lại hình. |
| 🧩 **Nhiều mẫu một lần** | Bật **Chọn nhiều mẫu**, chọn tối đa 12 mẫu, gõ nội dung một lần: mỗi mẫu ra 1 video (cả `POST /api/jobs/batch`, `--template 009,045`, MCP `templateIds`). |
| 🤖 **Cho AI agent gọi thẳng** | MCP server, CLI và REST. Claude, Codex hay agent bất kỳ: tạo video, gửi cảnh, xem thử, render, hẹn giờ, chép MP4 ra Google Drive. |
| ⏱️ **3 giây tới 10 phút** | Gõ `90` hoặc `1:30`. Video dài tự chia cảnh, mỗi khung là hàm thuần theo thời gian nên render ổn định. |
| 🇻🇳 **Tiếng Việt chuẩn** | 25 họ font có dấu tiếng Việt, tự kiểm font thiếu dấu, chữ tràn khung, chữ quá nhỏ trước khi render. |
| ✂️ **Edit video bạn tự quay** (thử nghiệm) | Thả clip nói trước máy, chọn kiểu edit: ReelsLab chép lời (Whisper large-v3 tiếng Việt), Claude cắt chỗ ngập ngừng, nói dở, nói lại, rồi thêm phụ đề theo từng chữ, zoom nhấn, reframe 9:16 theo mặt, nhạc của bạn tự hạ khi nói, tiếng động, chuẩn −14 LUFS. Sửa bằng lời ("bỏ 3 giây đầu", "zoom ít lại") mà không phân tích lại. Cài một lần: `node edit/setup.mjs` (Python 3.10–3.12, ~6 GB gồm model giọng). Tab trên giao diện, `node cli.mjs edit`, REST `/api/edits`, MCP `edit_video`. |

## Thư viện mẫu

<p align="center">
  <a href="templates/README.md"><img src="docs/img/readme/mau.jpg" alt="Lưới mẫu phong cách của ReelsLab" width="100%"></a>
  <br><sub>Mẫu nào cũng đã dựng thử bằng chính ReelsLab. Bấm để xem toàn bộ 145 mẫu kèm ảnh xem trước và tài liệu hướng dẫn EN/VI tại <a href="templates/README.md">templates/README.md</a>.</sub>
</p>

## Cài đặt

> **Repo riêng tư (`genrang123/reelslab`):** repo mới chưa có bản phát hành (GitHub Release) nào. Trên máy đích, hãy đăng nhập sẵn bằng [GitHub CLI](https://cli.github.com/) (`gh auth login` và `gh auth setup-git`) hoặc cấu hình thông tin đăng nhập Git có quyền truy cập `genrang123/reelslab` trước khi clone hoặc chạy bộ cài Windows.

### Windows: một file, bấm đúp

1. Đảm bảo Git có quyền truy cập repo riêng tư (dùng thông tin đăng nhập Git có sẵn như Git Credential Manager, hoặc chạy `gh auth login` rồi `gh auth setup-git`).
2. Bấm đúp [`ReelsLab-Setup.cmd`](install/windows/ReelsLab-Setup.cmd). Nếu có file `install.ps1` cùng thư mục thì bộ cài chạy thẳng file đó; nếu chạy độc lập, nó tải `install.ps1` từ nhánh `main` của `genrang123/reelslab` qua `gh api` đã đăng nhập (dự phòng URL raw công khai nếu repo mở) và kiểm tra hợp lệ trước khi chạy. Ngay cả khi chạy từ bản checkout cục bộ, bộ cài vẫn clone hoặc cập nhật vào thư mục cài đặt quản lý từ `https://github.com/genrang123/reelslab.git`, không cài các thay đổi chưa commit trong working tree.
3. Bộ cài tự kiểm và cài thứ còn thiếu qua `winget`: **Node 22+**, **ffmpeg**, **Google Chrome**, **Git** (thứ đã có thì bỏ qua). Cài mới sẽ đặt ở `%LOCALAPPDATA%\ReelsLab\app` (hoặc thư mục `-InstallDir` tuỳ chọn); nâng cấp từ bản LumReels cũ sẽ giữ nguyên ở `%LOCALAPPDATA%\LumReels\app` để không hỏng đường dẫn tuyệt đối của media trong `jobs/` và `edits/`. Sau đó bộ cài chạy `npm install`, tạo shortcut **ReelsLab** ở Desktop và Start Menu rồi mở app.
4. Lần đầu mở, màn **Kiểm tra máy** hiện ra: dán khoá Anthropic hoặc đăng nhập Claude Code, rồi bấm **Làm video đầu tiên**.

Hoặc clone bằng `gh` đã đăng nhập rồi chạy thẳng script cài Windows trong PowerShell:

```powershell
gh auth login
gh auth setup-git
gh repo clone genrang123/reelslab ReelsLab
powershell -ExecutionPolicy Bypass -File .\ReelsLab\install\windows\install.ps1
```

- Không cần quyền admin khi gói có bản cho riêng người dùng (`winget --scope user`); Node và Chrome có thể hỏi quyền admin một lần.
- Mặc định, bộ cài lấy mã từ `https://github.com/genrang123/reelslab.git` qua thông tin đăng nhập Git của máy (hoặc `gh auth setup-git`): chọn **tag phát hành ReelsLab mới nhất** (`v*`, `> v0.3.0`), hoặc quay về nhánh mặc định (`main`) kèm cảnh báo khi chưa có tag phù hợp. Ghim bản khác với `-Ref v0.4.0` (tag, commit hoặc nhánh), hoặc cài mã đã commit từ repo Git cục bộ bằng `-Repo <path> -Ref <commit>` (thay đổi chưa commit không được chép). Muốn chạy trực tiếp bản checkout hiện tại, hãy chạy `npm install && npm start` (hoặc mở `install/windows/start.cmd` sau khi `npm install`).
- Chạy lại an toàn: bản đã cài sẽ cập nhật tại chỗ và chạy `npm install`. Chỉ kiểm, không cài gì: `ReelsLab-Setup.cmd -DryRun`.
- Log: `%LOCALAPPDATA%\ReelsLab\install.log`. Máy chưa có `winget`: cài **App Installer** từ Microsoft Store rồi chạy lại.
- Gỡ: từ đúng thư mục app đang cài (`%LOCALAPPDATA%\ReelsLab\app` nếu cài mới, `%LOCALAPPDATA%\LumReels\app` nếu giữ thư mục cũ để bảo toàn đường dẫn tuyệt đối của media, hoặc thư mục `-InstallDir` tuỳ chọn), chạy `powershell -ExecutionPolicy Bypass -File ./install/windows/uninstall.ps1`. Video đã dựng được chuyển sang `~/.reelslab/backup-…` (hoặc `~/.lumreels/backup-…` ở bản cài cũ); khoá và giọng giữ nguyên trừ khi thêm `-Purge` (thư mục `-InstallDir` tuỳ chọn để người dùng tự xoá tay).

**Cho người phát hành (dev):** bộ cài từ GitHub chỉ thấy bản ReelsLab mới khi có tag `v*` (`> v0.3.0`) trên `genrang123/reelslab`. Phát hành: cập nhật `version` trong `package.json`, commit lên `main`, rồi
`git tag -a v0.4.0 -m "ReelsLab 0.4.0" && git push origin v0.4.0`. Tag theo dạng `vX.Y.Z` (bộ cài sắp theo số phiên bản, `v0.10.0` mới hơn `v0.9.0`).

### Cài thủ công (macOS, Linux, hoặc tự làm trên Windows)

Cần **Node 22+**, **ffmpeg** và **Google Chrome**. Với [GitHub CLI](https://cli.github.com/) đã đăng nhập (`gh auth login`), clone nhánh `main` của repo riêng tư và chạy app:

```bash
gh repo clone genrang123/reelslab ReelsLab
cd ReelsLab
npm install      # tự chép three/gsap và 25 họ font tiếng Việt
npm start        # mở http://127.0.0.1:4400
```

Hoặc dùng Git đã cấu hình thông tin đăng nhập (ví dụ sau khi chạy `gh auth setup-git` hoặc Git Credential Manager):

```bash
git clone https://github.com/genrang123/reelslab.git ReelsLab
cd ReelsLab
npm install
npm start
```

Nếu đã ở sẵn bản checkout ReelsLab cục bộ, bỏ qua bước clone và chạy thẳng `npm install && npm start` trong thư mục này (trên Windows có thể chạy `install/windows/start.cmd` sau khi `npm install`).

`npm start` kiểm bản mới trên GitHub trước và hỏi có cập nhật không (`git pull`, tự `npm install` nếu thư viện đổi). Giao diện cũng hiện thông báo khi có bản mới. Bỏ qua: `REELSLAB_SKIP_UPDATE=1`; tự đồng ý: `REELSLAB_AUTO_UPDATE=1`.

Chọn mẫu → gõ nội dung → chọn thời lượng, nhạc, giọng → **Tạo video**.

<p align="center"><img src="docs/img/ui-luoi-mau.png" alt="Giao diện ReelsLab: lưới mẫu bên trái, nội dung, thời lượng và âm thanh bên phải" width="88%"></p>

**AI nào dựng cảnh?** ReelsLab tự chọn theo thứ tự:

1. `api`: có khoá Anthropic (xem dưới).
2. `claude`: máy có [Claude Code](https://claude.com/claude-code) đã đăng nhập (`claude auth login`).
3. `agent`: không có cả hai thì job dừng chờ, agent bên ngoài viết cảnh qua MCP/REST rồi render.

Khoá Anthropic sai hoặc bị thu hồi (lỗi 401/403) mà máy có Claude Code thì job ở chế độ *Tự động* tự chuyển sang Claude Code; không có thì job báo lỗi kèm cách sửa.

**Khoá Anthropic.** Dán khoá trong app: nút **Kiểm tra máy** → ô *Dán khoá Anthropic* → **Lưu và kiểm tra** (app gọi `GET /v1/models`, không tốn token, báo khoá hợp lệ hay không). Khoá lưu ở `~/.reelslab/credentials.json` (đổi thư mục bằng `REELSLAB_HOME`), chỉ tài khoản của bạn đọc được (Windows: `icacls`, macOS/Linux: `chmod 600`), không ghi vào `.env` của repo, không hiện ra log hay giao diện (chỉ 4 ký tự cuối). Khi có nhiều nguồn, ReelsLab dùng theo thứ tự:

1. khoá nhập trong app (`~/.reelslab/credentials.json`);
2. biến môi trường `ANTHROPIC_API_KEY` của tiến trình;
3. `ANTHROPIC_API_KEY` trong file `.env` ở thư mục ReelsLab.

Bấm **Xoá khoá trong app** thì quay về khoá ở mục 2 hoặc 3 (nếu có). Đổi khoá trong app có hiệu lực ngay, không cần khởi động lại.

**Kiểm tra máy** (`GET /api/doctor`) liệt kê Node, ffmpeg, Chrome, ổ đĩa trống, AI dựng cảnh (bắt buộc) và khoá API, Claude Code, giọng đọc, Git, Ollama (tuỳ chọn), mỗi mục có cách sửa. Lần đầu mở app mà thiếu mục bắt buộc thì màn này tự hiện; đủ rồi mà chưa có video nào thì app hiện thẻ **Làm video đầu tiên** (mẫu 009, dọc 9:16, 10 giây, nội dung mẫu sẵn), bấm một nút là dựng.

**Giọng đọc** là tuỳ chọn: `pip install vieneu` (tiếng Việt), `pip install kokoro soundfile` (tiếng Anh), đều chạy trên máy; `pip install edge-tts` để dự phòng qua mạng. Nhạc và tiếng động không cần cài gì thêm.

## Nối với AI agent

```jsonc
// claude_desktop_config.json, .mcp.json, hay cấu hình MCP của agent bất kỳ
{
  "mcpServers": {
    "reelslab": { "command": "node", "args": ["/đường/dẫn/ReelsLab/mcp/server.mjs"] }
  }
}
```

Agent có các tool `list_templates`, `rewrite_script`, `create_video`, `submit_scene`, `preview_job`, `render_job`, `set_audio`… Ví dụ nhờ agent: *"Mỗi sáng 7h lấy tin mới, dựng video mẫu 009 dài 30 giây rồi để vào Drive."*

```bash
node cli.mjs make --template 009 --content nd.txt --duration 30 --at 2026-12-01T07:00
node cli.mjs make --template 009 --content nd.txt --ratio 16:9   # 9:16 (mặc định) · 16:9 · 4:3 · 3:4
```

Hướng dẫn có hình từng bước: **[docs/HUONG-DAN-KET-NOI-AGENT.md](docs/HUONG-DAN-KET-NOI-AGENT.md)**.

## Cách hoạt động

```
nội dung + mẫu ──► PROMPT (guidance của mẫu + luật viết cảnh)
                    │
                    ▼
           AI viết scene/index.html ──► xem thử 16 khung + kiểm font ──► AI tự sửa
                    │
                    ▼
     HyperFrames (Chrome headless) render 1080×1920 30fps ──► trộn nhạc · tiếng động · giọng ──► out.mp4
```

Mỗi cảnh là một trang HTML khai báo `VideoScene.define({ duration, render(t) })`: khung hình là hàm thuần theo `t`, nên dùng được DOM, SVG, Canvas, shader WebGL và Three.js mà vẫn render đúng từng khung.

## Tài liệu

| | |
|---|---|
| [docs/CHI-TIET.md](docs/CHI-TIET.md) | Biến `.env`, luồng job, CLI/REST/MCP đầy đủ, cây thư mục, âm thanh, **thêm mẫu mới** |
| [docs/HUONG-DAN-KET-NOI-AGENT.md](docs/HUONG-DAN-KET-NOI-AGENT.md) | Nối Claude, ChatGPT/Codex, hẹn giờ, xuất Google Drive |
| [engine/AUTHORING.md](engine/AUTHORING.md) | Luật viết cảnh cho AI (hoặc cho người) |
| [templates/GUIDANCE-SPEC.md](templates/GUIDANCE-SPEC.md) | Khuôn 12 mục để mô tả một phong cách |

## Giấy phép

[MIT](LICENSE). Render bằng [HyperFrames](https://www.npmjs.com/package/hyperframes) (Apache-2.0); font OFL. Repo không kèm video tham chiếu: mẫu nào cũng chỉ là bản mô tả phong cách bằng chữ, mọi chữ trên video lấy từ nội dung của bạn. Giấy phép bên thứ ba (GSAP không phải MIT): [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).

<p align="center"><sub>Làm bởi Lumtek · Việt Nam</sub></p>
