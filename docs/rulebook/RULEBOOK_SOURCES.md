# ルールブックの出典と、決めたこと

このファイルは、ルールブック（`CLAUDE.md` と `.claude/rules/`）の元になった資料の一覧。
Claude Code には自動では読み込まれない（人が確かめるためのファイル）。

## 1. 元になった資料

| ルールファイル | 元にした資料 | URL | ライセンス・注意 |
|---|---|---|---|
| 全体・04-java | 会社のJavaコーディング規約まとめ | 非公開（My_BOX リポジトリ） | 社内資料のため、この公開リポジトリには入れない |
| 00-process | V字モデルの考え方（TRACERY Lab.）、IPA 共通フレーム | https://tracery.jp/articles/entry/v-model-benefits ／ https://www.ipa.go.jp/archive/files/000004771.pdf | 対応表は一般的な考え方をもとに自作 |
| 01-requirements | IPA 非機能要求グレード2018 | https://www.ipa.go.jp/archive/digital/iot-en-ci/jyouryuu/hikinou/ent03-b.html | IPAの事業は2018年度で終了 |
| 01-requirements | IPA ユーザのための要件定義ガイド 第2版 | https://www.ipa.go.jp/archive/digital/iot-en-ci/jyouryuu/youkenteigi20190912.html | 参考書として紹介のみ |
| 01・02・03・09 | フューチャー アーキテクチャ設計ガイドライン | https://future-architect.github.io/arch-guidelines/ | CC BY 4.0 |
| 02-basic-design | C4 モデル | https://c4model.com/ | CC BY 4.0 |
| 02-basic-design | ADR（Michael Nygard 形式、MADR） | https://github.com/architecture-decision-record/architecture-decision-record ／ https://adr.github.io/madr/ | ― |
| 02・04-java | TERASOLUNA Server Framework for Java (5.x) 開発ガイドライン | https://terasolunaorg.github.io/guideline/ | 参考として紹介 |
| 03-detail-design | SQL Style Guide（命名） | https://www.sqlstyle.guide/ja/ | CC BY-SA 4.0 |
| 04-java | フューチャー Javaコーディング規約 | https://future-architect.github.io/coding-standards/documents/forJava/ | 会社規約にない項目の参考 |
| 04-sql | フューチャー SQLコーディング規約 | https://future-architect.github.io/coding-standards/documents/forSQL/ | ― |
| 05-review | Google Engineering Practices（日本語訳） | https://fujiharuka.github.io/google-eng-practices-ja/ | CC BY 3.0 |
| 05-review | Conventional Comments | https://conventionalcomments.org/ | ラベルは日本語に置きかえた |
| 05・07 | フューチャー コードレビューガイドライン ／ Gitブランチフローガイドライン | https://future-architect.github.io/arch-guidelines/documents/forCodeReview/code_review.html ／ https://future-architect.github.io/arch-guidelines/documents/forGitBranch/git_branch_standards.html | CC BY 4.0 |
| 06-test | JSTQB Foundation Level シラバス v4.0（テスト技法・欠陥レポート） | https://jstqb.jp/dl/JSTQB-SyllabusFoundation_VersionV40.J02.pdf | ― |
| 06-test | テスト観点の整理（JaSST・SQiP 資料） | https://www.jasst.jp/symposium/jasst21kyushu/pdf/S3.pdf | ― |
| 06-test | テストエビデンスの取り方 | https://minna-systems.co.jp/test/test-base/quality-assurance/test-evidence-how-to-take-2/ ／ https://qiita.com/UG_ichi/items/0a98e3fae8d6233367c3 | 企業・個人の記事。考え方だけを借りた |
| 06-test | バグ票の書き方 | https://qiita.com/errguess40/items/cf113e7e866ff1bbd387 | 個人の記事。考え方だけを借りた |
| 07-git | Conventional Commits 1.0.0 | https://www.conventionalcommits.org/ja/v1.0.0/ | ― |
| 08-release | Semantic Versioning 2.0.0 | https://semver.org/lang/ja/ | ― |
| 08-release | Keep a Changelog | https://keepachangelog.com/ | 分類名は日本語に置きかえた |
| 08-release | The Twelve-Factor App（3つの原則だけ採用） | https://12factor.net/ja/ | ― |
| 09-operation | Google SRE本「Postmortem Culture」 | https://sre.google/sre-book/postmortem-culture/ | ― |
| 10-security-docs | IPA 安全なウェブサイトの作り方 改訂第7版 | https://www.ipa.go.jp/security/vuln/websecurity/about.html | 内容の改訂は2015年が最後 |
| 10-security-docs | フューチャー テクニカルライティングガイドライン | https://future-architect.github.io/arch-guidelines/documents/forTechnicalWriting/technical_writing_guidelines.html | ― |

## 2. 資料どうしが食い違っていたので、決めたこと

| 内容 | 資料ごとの違い | このルールブックで決めたこと |
|---|---|---|
| Java のインデント | Google Java Style は空白2つ。会社規約・回答コードは4つ | **4つ**（会社規約を優先） |
| Java のコメント | 一般的な Javadoc（`/** */`）と、会社のテンプレート（`///`） | **会社のテンプレート** |
| SQL の予約語 | sqlstyle.guide は大文字。資料により流儀が違う | **予約語は大文字、名前は小文字** |
| SQL の並べ方 | sqlstyle.guide とフューチャー規約で違う | **フューチャー規約の形**（予約語を左にそろえ、1行1項目、カンマを前に） |
| ブランチの名前 | フューチャーは `feature/<チケット番号>` だけ | **`feature/` と `fix/` の2種類**（前の CLAUDE.md の形も残した） |
| コミットの型 | Conventional Commits の仕様で決まっているのは feat と fix だけ | **6つにしぼった**（feat・fix・docs・refactor・test・chore） |
| レビューの指摘ラベル | Conventional Comments は英語で種類が多い | **日本語の5つ**（【要修正】【提案】【質問】【軽微】【良い点】） |
| カバレッジ | フューチャーの開発ガイドライン例に「C0 90%程度」 | **【推奨】の目安**にとどめた（数字だけを目的にしない） |

## 3. 本文まで確かめていない資料（使う前に一読する）

- フューチャー「はじめての非機能要件」「PostgreSQL設計ガイドライン」「ログ設計ガイドライン」「テクニカルライティングガイドライン」「Markdown設計ドキュメント」：目次と概要だけ確認。
- フューチャー SQLコーディング規約の PostgreSQL 版：Oracle 版で確認したルールをもとにした。
- JaSST・SQiP のテスト観点の資料：概要だけ確認。
- 調べていないもの：OWASP、ITIL（変更管理・監視）、AWS Well-Architected。運用・セキュリティを強くするときの次の候補。
