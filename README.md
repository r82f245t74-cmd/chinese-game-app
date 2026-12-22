# 中国語ゲーム「顔」アプリ

中国語聞き当てゲーム（1日10問）の義務化機構のための自作iOSアプリ。
ホーム画面ウィジェットと**ライブアクティビティ**（ロック画面／Dynamic Island）に
「顔」を出し、夜の時間帯と進み具合で顔が変わることで未達の圧をかける。

- 顔は5種：通常（calm）／21時〜焦り（panic）／22時〜悲しい（sad）／23時〜走る（run）／クリア時（happy）
- 顔の判定はアプリ側の共通ロジック（`Sources/Shared/FaceState.swift`）に一本化。
  本体アプリとWidget拡張の両方に同じファイルをコンパイルする
- データは公開リポジトリ `chinese-game-state` の `state.json`
  （`{date, answeredToday, target, streakDays, updatedAt}` の事実のみ）を取得する。
  トークンは使わない。`date` が当日（Asia/Tokyo）でないデータは使わず、前回の状態を維持する
- ライブアクティビティの表示側はネットワークに触れない。取得は本体アプリが行い、
  ActivityKitの更新で表示に渡す。顔はアプリを開いた時点で固定され、
  カウントダウン（24時まで）だけが `Text(timerInterval:)` で自動で進む

設計の正本は計画書 v2（`live-activity-app-plan.md`、Muse側で管理）。

## 構成

| パス | 内容 |
|---|---|
| `project.yml` | XcodeGen定義（アプリ本体＋Widget拡張の2ターゲット） |
| `Sources/App/` | SwiftUI本体：状態表示、state.json取得、ライブアクティビティ開始/更新/終了 |
| `Sources/Widget/` | WidgetKit拡張：ホーム画面ウィジェット＋ライブアクティビティ表示。顔PNGはここのアセットカタログに同梱 |
| `Sources/Shared/` | 両ターゲット共有：顔判定、`GameState`、ActivityAttributes |
| `.github/workflows/build.yml` | CI：未署名IPAをビルドして成果物にする |

- 本体：`com.jin.chinesegame` / 拡張：`com.jin.chinesegame.widget`
- Deployment Target：iOS 17.0

## ビルドとインストールの流れ

1. このリポジトリにpushする（またはActionsタブから手動実行）
2. GitHub Actions（macos-15）が XcodeGen → xcodebuild（`CODE_SIGNING_ALLOWED=NO`）で
   **未署名IPA** を作り、成果物 `app-ipa` としてアップロードする
3. 成果物の `ChineseGame-unsigned.ipa` をダウンロードする
4. iPhoneの **SideStore** でIPAを開いてインストールする（署名はSideStoreが行う）

公開リポジトリならGitHub Actionsの標準ランナーは無料。

## 無料プロビジョニングの制限

- **7日で失効**する。SideStoreで期限前にRefreshする運用が前提
- 同時にインストールできる無料署名アプリは **3つまで**（SideStore自体が1枠を使う）
- App IDは週10個まで（このアプリは本体＋拡張で2個）
- ライブアクティビティのプッシュ更新（APNs）は有料のみ。更新はローカルのみ
  （アプリを開いたタイミングで反映される）

## 復旧手順（SideStoreが壊れた時）

1. アプリが開かなくなったら、まずSideStoreを開いてRefreshを試す
2. SideStore自体が失効していたら、Windows PCで初回設定（iloader）をやり直す
3. それでも直らなければ、IPAをダウンロードし直して再インストールする
   （データは同じBundle IDなら保持される）
