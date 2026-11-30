# ルート天気（route-weather）

ブルベ（長距離自転車）向け、コース上の通過時刻ごとの天候予報を表示するブラウザアプリ。
要件は `docs/RDD_06.md` が正。判断に迷ったら本書より RDD_06 を優先し、RDD_06 に書いていないことは実装側の裁量。

## 今やっていること

フェーズ1 は 2026-09-05 に完了・公開済み（https://route-weather.jp/）。v2.0.0（2026-09-27）で Beta を終了し UI を整理した（`docs/UI_V2.md`）。
v3.0.0（2026-11-05）で、地図を画面いっぱいに敷き、下から引き出すシート（PC は左の欄）に要点と区間表を置く画面に変えた（`docs/UI_V3.md`。タイムライン概要と地図の全画面表示は外した：利用者判断）。
2026-11-06：v3 は見やすさの点で不評のため正規 URL（`main`）は v2.0.4 に戻し、v3 はこのブランチ `v3` で煮詰める。確認用に https://beta.route-weather.jp（Cloudflare Workers の静的アセットだけの「route-weather-beta」。設定は `beta/wrangler.jsonc`、`scripts/deploy-beta.sh` で手元から配置。`beta/_headers` で検索避け（配置のときだけサイトの直下に写す。`main` に入っても正規 URL には効かせないため））に置く。完成したら改めて `main` に入れて正規 URL で公開する。Ride with GPS の OAuth は戻り先が正規 URL 固定のため beta では使えない（URL 貼り付けは中継の許可リストに beta を足して使える）
2026-11-30：v3 を煮詰め終え（v3.0.2〜v3.1.1）、正規 URL を v2.0.5 から **v3.1.1** に差し替えた（利用者判断）。`main` は v3 と同じ中身。念のため v2.0.5 に戻せるようにしてある（下の「v3 の公開の記録と、v2.0.5 への戻し方」）。確認用の beta（https://beta.route-weather.jp）は同日に閉じた（利用者判断。Worker「route-weather-beta」を削除、中継の `ALLOWED_ORIGINS` から外した、`beta/`・`scripts/deploy-beta.sh` を削除）。以後の開発と公開は `main` で行う（ブランチ `v3` は公開時点のまま残してある）
フェーズ2（`docs/RDD_06.md` §8）を実装中。実装済み：区間別速度（P-4）、走行中の再計算（P-5）、コース反転（C-7）、最近のコース（C-8）、
注意報・警報の区間紐付け（V-7）、体感温度・湿度・日照（V-8）、画像共有（V-9）、ダークモード（V-10）、アメダス実況、PWA、OSM タイルの静的地図。
V-6 本地図は Leaflet で実装済み（2026-09-05 に利用者が許可）。Android 実機確認済み。キューシート変換ツール連携（C-9）はツール未作成のため対象外。

## 守ること

- 静的サイト。ビルド手順を作らない。サーバ側処理は `worker/` の中継 1 本（Ride with GPS 公式 API への転送のみ。ADD_03）に限り、それ以外は作らない。構成は `index.html`（HTML/CSS）＋ `about.html`（このサイトについて：使い方・データの扱い・出典・免責の全文）＋ `js/core.js`（純粋関数、ES Module）＋ `js/app.js`（画面・取得層）＋ PWA 用の `sw.js`・`manifest.webmanifest`・`icons/`。`vendor/` を更新したら `sw.js` の VERSION を上げる
- ファイルから読み込んだコースは端末内で処理し、外部に送らない。Ride with GPS 連携ではルート番号と privacy_code だけを中継経由で送り、中継はルートの内容を保存・記録しない（フッターの文言と一致させる）
- 予報は気象庁モデルのみ。Open-Meteo `/v1/jma` で、4 日先まで `jma_msm`、5〜11 日先は `jma_gsm`。気象庁以外のモデル（`/v1/forecast` 等）は使わない。11 日より先は「予報範囲外」。4 日より先は「傾向モード」として粒度を落として表示する（RDD_06 F-8／F-9／V-11。v3.0.0 から区間表を 50 km 刻みにし、相対風の色と風の矢印も出す：利用者判断）
- 気象庁ホームページ（`www.jma.go.jp/bosai/`）への直接アクセスは注意報・警報（`warning/data/r8/`、2026 年改正後の形式。旧 `warning/data/warning/` は更新停止）・アメダス・区域表に限る。市区町村の判定は国土地理院の逆ジオコーダを使い、結果は端末内に保持して同じ地点を再送しない
- 地図は OpenStreetMap 標準タイル（モノクロ表示。タイルは CORS で読み込み、端末内でキャンバスにモノクロ・ダークでは反転して描く `monoTileLayer`。CSS の filter だけに頼らない：iPhone Safari のフルページのスクリーンショットでカラーに戻るため）。利用ポリシーに従い、表示範囲外の先読み・一括取得・オフライン保存はしない。出典は凡例の下に常に出す（シートなどの下に隠さない）。タイルの URL は `TILE_URL` の 1 か所。区間表に合わせて地図を動かすのはスクロールが止まってから 1 回だけ、拡大率は固定して `setView`（`flyTo` は使わない）
- 第一対象は iPhone Safari。ドラッグ＆ドロップ前提の UI にしない。`<input type="file">` で「ファイル」アプリから読む
- 外部ライブラリは Garmin FIT SDK（`vendor/fitsdk/`）と Leaflet（`vendor/leaflet/`、本地図用）のみ。それ以外を足したいときは理由を書いて確認を取る。Leaflet が読めない場合は静的な略地図にフォールバックする
- 色は意味を持つものだけ（向かい風＝赤系、横風＝黄系、追い風＝緑系、降水＝青系、夜間＝暗帯、仮眠＝紫帯）。地・文字・主ボタンはロゴに合わせた「森と生成り」（`--paper` `--ink` `--brand` `--link`。v2.0.0）で、意味色とは別に持つ
- 文字の大きさは 11・13・15・17・20 px の 5 段階（図の目盛り・地図の出典は 10、入力欄は iOS の拡大防止で 16）。書体は端末の標準書体
- 画面の補足文は増やさない。説明は ⓘ（`button.info` ＋ `aria-controls` の `.help`）で開閉し、全文は `about.html` に置く。フッターは出典と免責の 1 行・モデル初期時刻・このサイトについて
- POI（GPX の `<wpt>`）は無視する。エラーにもしない
- 出典表示（気象庁 数値予報 — Open-Meteo 経由）を常時表示する（フッターの 1 行。地図上は OSM の出典）
- UI の文言は日本語。コード内コメントも日本語で可
- 出走日時は 4 日前の 0:00（JST）以降のみ受け付け（`RW.const.START_BACK_DAYS`）、初期値は現在より先の最も近い 06:00（v1.1.2、`RW.fmt.minStart` / `nextStart`）。1200 km・90 時間の走行中でも実際の出走時刻を入れられるようにするため。予報の取得は過去 5 日分まで（`PAST_DAYS_MAX`）

## v3 の公開の記録と、v2.0.5 への戻し方

- 2026-11-27：`main` を v3 に「中身は v3 のまま」取り込んだ（`git merge -s ours main`。`main` の「v2.0.4 に戻す」346dfae を v3 に反映させずに履歴だけつなぐため）
- 2026-11-30：`sw.js` の VERSION を上げ（rw-v12）、`main` を v3 まで早送り（`git merge --ff-only v3`）して v3.1.1 を正規 URL で公開。タグ `v3.1.1`。差し替え直前の `main`（v2.0.5 と、版を変えずに入れた共有画像の変更まで：d5b5baf）にタグ **`v2.0.5-final`** を打ってある
- **v2.0.5 に戻すとき**（利用者の指示があってから）：
  1. `git checkout main && git pull`（作業ツリーをきれいに）
  2. `bash scripts/rollback-to-v2.sh`：`main` に「中身を `v2.0.5-final` と同じに戻す」コミットを 1 つ足す（履歴は消さない。push はしない。中身が一致しないときは止まる）。`.github/`（配置のワークフロー）だけは今のものを残す
  3. `git push origin main` → Actions の完了を待つ → 正規 URL でフッターが v2.0.5 になったことを確認（`sw.js` は v2 の rw-v10 に戻り、内容が変わるので端末側のキャッシュは作り直される）
  - `git reset`／強制 push で履歴を巻き戻さない。戻したあとは `main` の中身が v2 になるので、`scripts/` と本書の v3 向けの記述は `main` から消える（ブランチ `v3` とタグ `v3.1.1` には残る）
  - 戻したあとでもう一度 v3 を出すときは、2026-11-27 と同じく v3 側で `git merge -s ours main` をしてから `main` を早送りする（普通にマージすると「戻す」コミットが効いたままになる）
- 配置の注意（2026-11-30）：`actions/deploy-pages` に、成果物のアップロード直後だと「Found 0 artifact(s)」で配置が失敗する不具合がある（actions/deploy-pages#451。v3.1.1 の公開で 3 回続けて失敗）。`.github/workflows/pages.yml` に、配置の前に 20 秒待つステップを入れて回避している。失敗したジョブの「再実行」は成果物が 2 つになって必ず失敗するので、やり直すときは `gh workflow run pages.yml --ref main` で新しい実行を起こす
- beta は 2026-11-30 に閉じた。また試作を別 URL で見せたくなったら、v3.1.1 のタグにある `beta/wrangler.jsonc`・`beta/_headers`・`scripts/deploy-beta.sh` を戻し（Cloudflare Workers の静的アセットだけの Worker ＋ 独自ドメイン、`_headers` で検索避け）、中継の `ALLOWED_ORIGINS` に足して配置する。`wrangler pages project create` は使わない（作業フォルダを丸ごと上げてしまう）

## DNS

- route-weather.jp の DNS は Cloudflare（無料プラン、ネームサーバー `buck`／`donna.ns.cloudflare.com`）で管理する（2026-09-27 にお名前.com レンタルサーバーの DNS から移管）。ドメインの契約はお名前.com
- GitHub Pages（A ×4・www の CNAME）と mail の A は必ず「DNS のみ」（灰色の雲）。MX・SPF・DKIM はお名前.com のメール用で、消さない
- 元に戻すときはお名前.com でネームサーバーを `ns-rs1.gmoserver.jp`／`ns-rs2.gmoserver.jp` に戻す

## 参考

- `mock/brevet_weather_mock.html`：表示イメージ。予報値はダミーだが GPX 解析・距離/方位計算・描画の原型として流用してよい
- `samples/*.gpx`：動作確認用コース

## 検証

- `plan`／`wind`／`sun`／`forecast`／`course` は純粋関数にし、`js/core.js` にまとめる（DOM・fetch を使わない）。`test/_load.mjs` が直接 import する
- テストは `node --test "test/*.test.mjs"`（GitHub Actions でも公開前に実行される）
- 描画は iPhone 実機（幅 375–430 px）で確認してから公開する
- 公開は `main` への push → GitHub Pages
- 版を上げるときは、フッターの `#appVersion` に加えて `index.html` の `js/app.js?v=` と `js/app.js` 先頭の `./core.js?v=` も同じ版にする。版を変えずに JS を直すときは `?v=1.5.3-2` のように枝番を付ける（GitHub Pages の 10 分キャッシュで新旧の app.js／core.js が混ざるのを防ぐ。v1.5.3 から）

## 追加機能 ADD_01（現在位置から予報を再取得）

- 仕様は `docs/ADD_01.md`。P-5 の再計算関数を拡張する形で実装し、別系統の再計算ロジックを作らない
- 位置情報は端末内でコース上距離に変換するためだけに使う。座標を外部に送らない
- `getCurrentPosition` を 1 回呼ぶ。`watchPosition` は使わない
- 時刻は端末時計を使う。NICT への時刻の問い合わせは v3.0.5（2026-11-28）でやめた（404 と CORS で常に失敗していたため。NICT が CORS 付きで再開したら戻せる。経緯は `docs/ADD_01.md`）
- デバッグ用の位置手入力（R-25）は実装・実機確認を終えたため v1.2.0 で画面から外した（2026-09-13）。再テストが必要なら git 履歴（v1.2.0 タグ直前）から戻す

## 追加機能 ADD_02（地図の全画面表示）

- v3.0.0 で地図が常に画面いっぱいになったため外した。以下は v1.3.0〜v2.0.4 の記録
- 仕様は `docs/ADD_02.md`（v1.3.0 で実装済み）。Leaflet のインスタンスは再生成せず、`#mapWrap` のクラス切り替えと `invalidateSize()` で広げる
- iPhone Safari は全画面 API が使えないため擬似全画面（`position: fixed` ＋ `100dvh`）。使える環境では `requestFullscreen` も併用する
- 閉じる操作（×・Esc・`fullscreenchange`・`popstate`）は 1 つの関数（`mapFullClose`）に集約する

## 追加機能 ADD_03（Ride with GPS 連携）

- 仕様と調査結果は `docs/ADD_03.md`。Stage 1（公開ルートの URL 貼り付け、C-5）は v1.4.0、Stage 2（OAuth で自分のルート一覧、C-6）は v1.5.0 で実装
- RwGPS は公式 API v1（`/api/v1/routes/{id}.json`、`x-rwgps-api-key`）だけを使う。鍵なしで取れる旧 `/routes/{id}.json` は非公式なので使わない
- 中継は `worker/src/index.mjs`（Cloudflare Workers、独自ドメイン `https://api.route-weather.jp`（v1.5.4 から。旧 workers.dev の住所は 2026-10-12 に閉じた）、手元から `npx wrangler deploy`）。Origin を許可リストで限定し、秘密（運用者の OAuth アクセストークン `RWGPS_ACCESS_TOKEN`（`worker/setup-oauth.sh` で発行・登録）と `RWGPS_CLIENT_SECRET`）は `wrangler secret` で登録する。秘密を repo や会話に置かない
- 中継の URL は `js/app.js` の `RWGPS_RELAY`、OAuth の client_id は `RWGPS_CLIENT_ID`（公開値）。利用者のトークンは端末内 `rw:rwgps` にのみ保持し、一覧・本文は端末から RwGPS を直接呼ぶ。ローカル確認は `?relay=http://localhost:8787&rwgpsapi=http://localhost:8787`（localhost のみ受け付ける）
