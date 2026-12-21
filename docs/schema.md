# 数据模型与应用更新协议规范

## 1. 教材版本 ID 命名
格式：`<出版社>_<改版年份>_<学科>`
- `tongbian_2026_zh`：统编版语文（2026 新版）
- `renjiao_2026_math`：人教版数学（2026 新版）
- `pep_2026_en`：人教版 PEP 英语（2026 新版）

## 2. 课程树节点 ID 命名
格式：`<学科>_g<年级><a上|b下>_u<单元>[_l<课>]`
- 示例：`zh_g4a_u1`、`zh_g4a_u1_l1`、`math_g4a_u4`、`en_g4a_u1`

## 3. 知识点内容块 (`blocks`)
支持以下块类型：
- `concept`：核心概念（`title`, `text`）
- `tip`：记忆口诀/学习技巧（`text`）
- `pitfall`：常见易错点（`text`）
- `example`：典型例题（`stem`, `steps[]`, `answer`）
- `vocab`：语文生字词或英语核心词汇列表（`items: [{ word, phonetic, meaning, example }]`）
- `poem`：古诗词/重点句（`title`, `author`, `lines[]`, `note`）
- `svg`：内联矢量图（`title`, `svg`）

## 4. 题型 (`q_type`)
- `single_choice`：单选题（`options: [{ key, text }]`）
- `true_false`：判断题（`answer`: `"T"` 或 `"F"`）
- `fill_blank`：填空题（支持 `answer_aliases` 多种等价写法）
- `short_answer`：主观/应用/简答题（展示参考解析 + 孩子/家长自评是否掌握）

## 5. 应用内版本更新检测协议（仅 Supabase 通道）

App 启动后（以及“设置 → 检查新版本”手动点击时）仅查询 **Supabase `app_releases` 表**（避免国内直连 GitHub API 超时或下载中断）：
- 请求：`GET /rest/v1/app_releases?platform=eq.android&is_published=eq.true&order=version_code.desc&limit=1`（仅携带公开 `apikey`）
- 判定：若 `version_code > 当前构建号` 或语义化版本号更高，则弹出更新弹框。
- 安装包托管：推荐上传 `arm64-v8a` 瘦身包（约 20 MB）至 Supabase Storage 公开 Bucket `releases`，并将 Public URL 写入 `app_releases.apk_url`。
- GitHub 仓库仅负责代码托管与版本历史，不再作为手机端更新检测源。
- 孩子隐私原则：Supabase 关闭匿名登录并收回个人学习记录表的读写权限；练习历史与错题本 **100% 仅保存在手机本地 SQLite**。

### 更新弹框交互
- 显示：新版本号、当前版本号、文件大小、发布日期、更新内容（`changelog`）。
- 按钮：
  - **立即更新**：使用 `dio` 下载 APK 到应用缓存目录并显示实时进度条，完成后调用 Android 系统安装器拉起安装（兼容 Android 8+ `REQUEST_INSTALL_PACKAGES` + `FileProvider`）；若下载/安装异常则提供“浏览器打开下载”兜底。
  - **稍后再说**（非强制更新时）：关闭弹框，下次启动再提醒。
  - **跳过此版本**（非强制更新时）：写入本地 `SharedPreferences`，直到出现更高版本才再次提示。
- 强制更新（`is_force == true` 或 `currentBuild < min_supported_code`）：隐藏关闭与跳过按钮。

## 6. 练习历史快照规范
`practice_attempts.snapshot` 保存答题当时的题目 JSON，包括 `id`、`stem`、`options`、`answer`、`explanation`、`media`、`subject`、`knowledge_point_ids`，保证后续修订题库后历史记录与错题本仍可完整回看。
