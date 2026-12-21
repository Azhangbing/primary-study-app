# 小学学习宝 (primary-study-app)

面向自家孩子的小学全科（语文、数学、英语）知识讲解与题库练习 Android App。
**第一阶段**：对齐 **2026 秋季新版四年级上册**（统编版语文 + 人教版数学 + 人教版 PEP 英语），采用 **Flutter 离线优先 + Supabase 云端同步 + 应用内版本更新检测**。

## 目录结构

```text
primary-study-app/
├── app/                     # Flutter Android 客户端（离线 SQLite + Supabase 同步 + 应用内更新）
├── content-pipeline/        # Python 内容生产、校验、SymPy 数学验算与发布工具链
│   ├── curriculum/          # 2026 新版教材目录树 JSON
│   ├── lessons/             # 知识点讲解 JSON
│   ├── questions/           # 分年级分单元题库 JSON
│   ├── generators/          # 数学参数化无限出题器
│   └── scripts/             # validate.py / verify_math.py / export_seed.py / publish_supabase.py
├── supabase/
│   └── migrations/          # PostgreSQL 建表 SQL 与 RLS 安全策略
└── docs/
    ├── schema.md            # 数据模型与更新协议规范
    └── textbook_2026_g4.md  # 2026 新版四年级教材目录核对表
```

## 核心特性

- **教材对齐**：严格按照 2026 秋季全国全面启用的新版教材编排四年级上册目录（预留 `edition` 字段支持后续扩展其他版本与年级）。
- **讲解 + 练习闭环**：`年级 → 科目 → 单元/课 → 知识点讲解 → 专项练习 → 分步解析`。
- **历史与错题复习**：保留答题时的题目快照，自动归集错题本，支持重做与掌握度追踪。
- **数学自动验算 & 参数化出题**：静态题库经 `SymPy` 脚本验算，高频计算题支持离线无限随机出题。
- **应用内更新弹框**：启动时仅检测 **Supabase `app_releases` 表**并从 Supabase Storage 公开桶 `releases` 下载瘦身 `arm64-v8a` APK（约 20 MB，避免国内直连 GitHub 超时）。
- **隐私与安全**：Supabase 关闭匿名登录并收回个人学习记录表权限，仅作为公开题库与安装包只读源；**孩子的练习历史和错题本 100% 仅保存在手机本地 SQLite**。
- **GitHub 职责**：仅用于托管代码与版本历史。

## 快速开始

### 1. 校验与导出内容数据
```bash
cd content-pipeline
python3 -m venv .venv && .venv/bin/pip install -r requirements.txt
.venv/bin/python scripts/validate.py
.venv/bin/python scripts/verify_math.py
.venv/bin/python scripts/export_seed.py
```

### 2. 运行 / 打包 Android APK
```bash
cd app
flutter pub get
# 离线模式直接运行或打包：
flutter build apk --release
# 接入 Supabase 云端（替换为你的项目 URL 与 anon key）：
flutter build apk --release \
  --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=YOUR_ANON_KEY
```

### 3. 发布新版本触发手机端更新弹框
1. 递增 `app/pubspec.yaml` 中的 `version: X.Y.Z+BUILD`。
2. 打包 APK 并上传到 GitHub Releases（推荐同步打 Git tag `vX.Y.Z`）。
3. 若使用 Supabase 加速/兜底检测，向 `app_releases` 表插入一条新记录（`version_name`, `version_code`, `apk_url`, `changelog`, `is_force`）。
4. 手机端下次打开 App 时，会自动弹出更新提示框。

详见 [docs/schema.md](docs/schema.md) 和 [docs/textbook_2026_g4.md](docs/textbook_2026_g4.md)。
