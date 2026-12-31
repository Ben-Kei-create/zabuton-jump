# 座布団ジャンプ | ZABUTON JUMP

GiveTexの[座布団ジャンプ](https://www.givetex.org/game/zabuton-jump/)をiPhone向けに再構築したネイティブゲーム。SwiftUI + Canvas、固定120 Hzの独立したゲームロジック。WebViewやネット接続、外部SDKは使用しません。

## 遊び方
- 左右から滑ってくる座布団にタイミングよくジャンプ。着地すると1枚。
- 5枚から登場する回転扇子は飛び越え、座布団は通過させない。
- 中央着地で「お見事！」。10枚ごとの演出、寄席→青空→夕焼け→夜空→宇宙→天の川→極楽→黄金→天の高座。
- v1.1：原版のジャンプ速度・重力・段位を維持し、難易度帯・出現パターン・座布団の幅を再設計。初回は3枚まで練習（失敗しても継続）、扇子予告、着地面の交差判定、最大連続お見事記録、失敗時の助言、タッチ開始でジャンプ、短い再挑戦導線を追加。
- シンプルな和モダンのアプリアイコン、同じ生成アートを用いたタイトル画面、Canvasの金屏風・ちょうちん・織物風の座布団・雲、拍子のある効果音と触覚。
- ベスト記録を端末内保存。「もう一席」、一時停止、設定、操作説明。

## 起動
Xcode 16以降、iOS 17以降のiPhone用。 `ZabutonJump.xcodeproj` を開き、ZabutonJump scheme、iPhone Simulatorを選んでRun。実機／Archiveには本人のSigning TeamとBundle IDの確認が必要です。 `project.yml` も用意しています。

```bash
swift test
xcodebuild -project ZabutonJump.xcodeproj -scheme ZabutonJump -configuration Debug -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO build
```

CIは上記を実行します。ゲームテストには3シードで300枚に到達する自動操作・練習リトライ・端の着地の重なり検証を含みます。これは人間の難易度や操作感の実証ではありません。実機デザイン、操作の手触りは別途検証が必要です。公開前に60fps挙動、初回導線・各難度・扇子・バックグラウンド復帰、iPhone SE系を含むレイアウトを実機評価し、App StoreのBundle ID・年齢・プライバシーなどを確認してください。価格／広告／課金は未決定で、現時点では広告・課金SDKなし。

## アセット
AppIconとHeroはOpenAIの画像生成で制作した、紺・朱・クリーム色を基調にしたオリジナルのミニマルなイラスト（文字なし、アイコン1024×1024 RGB）。ゲーム内はコードによるベクターCanvas。効果音は短いオリジナル合成音でBGMなし。
