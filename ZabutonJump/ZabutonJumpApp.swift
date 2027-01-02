import SwiftUI
import UIKit

@main struct ZabutonJumpApp: App {
    var body: some Scene { WindowGroup { MainView().preferredColorScheme(.dark) } }
}

struct MainView: View {
    @StateObject private var session = Session()
    @Environment(\.scenePhase) private var phase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var tutorial=false
    @State private var settings=false
    @State private var ranks=false

    var body: some View {
        GeometryReader { geometry in
            let width=min(geometry.size.width,geometry.size.height*0.75)
            ZStack {
                Ink.sumi.ignoresSafeArea()
                ZStack {
                    if session.game.mode == .title { home }
                    else {
                        StageArt(game:session.game,reducedMotion:reduceMotion)
                        if session.game.mode == .playing && !session.isPaused && !session.watchingReplay {
                            JumpSurface(action:session.jump)
                                .accessibilityLabel("ジャンプ")
                                .accessibilityHint("座布団に着地し、扇子を飛び越えます")
                                .accessibilityAddTraits(.isButton)
                                .accessibilityAction{session.jump()}
                        }
                        VStack(spacing:10) {
                            HUD
                            if session.game.mode == .playing { gameplayHint.allowsHitTesting(false) }
                            Spacer(minLength:0)
                        }.padding(.horizontal,16).padding(.top,max(50,geometry.safeAreaInsets.top+8))
                        .padding(.bottom,max(28,geometry.safeAreaInsets.bottom+12))
                        if session.game.mode == .result { result }
                        if session.isPaused { pauseOverlay }
                    }
                }.frame(width:width,height:geometry.size.height).clipped()
            }
            .onAppear{session.logicalHeight=Double(geometry.size.height/max(1,width)*360)}
            .onChange(of:geometry.size){_,size in session.logicalHeight=Double(size.height/max(1,min(size.width,size.height*0.75))*360)}
        }.ignoresSafeArea()
        .onAppear{session.activate()}
        .onDisappear{session.deactivate()}
        .onChange(of:phase){_,new in if new != .active {session.pause()} else {session.refreshDaily()}}
        .sheet(isPresented:$tutorial){tutorialSheet.presentationDetents([.medium,.large])}
        .sheet(isPresented:$settings){settingsSheet.presentationDetents([.medium])}
        .sheet(isPresented:$ranks){rankSheet.presentationDetents([.large])}
    }

    private var home: some View {
        GeometryReader { proxy in
            let compact = proxy.size.height < 650
            VStack(spacing:0) {
                HStack {
                    HStack(spacing:6) { Image(systemName:"sparkle").font(.caption);Text("寄席遊戯").font(.caption.weight(.heavy)).tracking(3) }
                    Spacer()
                    Button {settings=true} label:{Image(systemName:"gearshape").font(.system(size:19,weight:.semibold)).frame(width:44,height:44).background(.white.opacity(0.07),in:Circle()).overlay(Circle().strokeBorder(Ink.gold.opacity(0.4)))}
                        .accessibilityLabel("設定")
                }.foregroundStyle(Ink.gold)
                Spacer(minLength:8)
                Text("座布団").font(.system(size:min(compact ? 38 : 55,proxy.size.width*0.145),weight:.black,design:.serif)).tracking(1.5)
                Text("ジャンプ").font(.system(size:min(compact ? 34 : 48,proxy.size.width*0.125),weight:.black,design:.serif)).tracking(2)
                Image("Hero").resizable().scaledToFit()
                    .frame(height:max(100,min(proxy.size.height*(compact ? 0.16 : 0.22),255)))
                    .clipShape(RoundedRectangle(cornerRadius:18))
                    .overlay(RoundedRectangle(cornerRadius:18).strokeBorder(Ink.gold.opacity(0.8),lineWidth:1.5))
                    .padding(.horizontal,12).padding(.top,8)
                    .accessibilityHidden(true)
                HStack(spacing:9){
                    VStack(alignment:.leading,spacing:2){
                        Text("最高記録").font(.system(size:10,weight:.bold)).tracking(1.7).foregroundStyle(Ink.gold)
                        HStack(alignment:.firstTextBaseline,spacing:3){Text("\(session.best)").font(.system(size:compact ? 27 : 35,weight:.black,design:.rounded)).monospacedDigit();Text("枚").font(.caption.weight(.bold))}
                        Text("連続お見事：\(session.bestChain)").font(.system(size:11,weight:.medium)).foregroundStyle(Ink.ivory.opacity(0.82))
                    }
                    Spacer()
                    Text(Game.rank(session.best)).font(.system(size:15,weight:.black,design:.serif)).padding(.horizontal,15).padding(.vertical,9).background(Ink.vermilion.opacity(0.88),in:Capsule())
                }.padding(.horizontal,14).padding(.vertical,10).background(.white.opacity(0.055),in:RoundedRectangle(cornerRadius:12)).padding(.top,10)
                Spacer(minLength:10)
                primary("はじめる",icon:"play.fill",action:session.begin)
                Button(action:session.daily) {
                    HStack {
                        Image(systemName:"calendar").font(.system(size:15,weight:.bold))
                        Text("日替わりの一席").font(.system(size:17,weight:.black,design:.serif))
                        Spacer()
                        Text("最高 \(session.dailyBest)枚").font(.system(size:12,weight:.bold)).monospacedDigit()
                    }.foregroundStyle(Ink.ivory).padding(.horizontal,13).frame(minHeight:44)
                    .background(Ink.indigo,in:RoundedRectangle(cornerRadius:10))
                    .overlay(RoundedRectangle(cornerRadius:10).strokeBorder(Ink.gold.opacity(0.75)))
                }.padding(.top,8).buttonStyle(PressStyle())
                HStack(spacing:6) {
                    Button("遊び方"){tutorial=true}
                    Button("段位表"){ranks=true}
                    if session.lastReplay != nil {Button("REPLAY",action:session.replay)}
                }.font(.system(size:13,weight:.bold)).foregroundStyle(Ink.gold)
                 .buttonStyle(.borderless).frame(minHeight:40)
            }
            .foregroundStyle(Ink.ivory)
            .padding(.horizontal,24).padding(.top,max(compact ? 28 : 48,proxy.safeAreaInsets.top+15)).padding(.bottom,max(compact ? 18 : 30,proxy.safeAreaInsets.bottom+14))
            .frame(maxWidth:.infinity,maxHeight:.infinity)
            .background(LinearGradient(colors:[Ink.sumi,Ink.indigo,Ink.sumi],startPoint:.topLeading,endPoint:.bottomTrailing))
        }
    }
    private var HUD: some View {
        HStack(alignment:.top) {
            VStack(alignment:.leading,spacing:1) {
                Text(Game.zone(session.game.score)).font(.system(size:12,weight:.heavy,design:.serif)).tracking(2).foregroundStyle(Ink.gold)
                Text(recordHUDText).font(.system(size:11,weight:session.celebratingRecord ? .heavy : .semibold))
                    .monospacedDigit().foregroundStyle(session.celebratingRecord ? Ink.gold : Ink.ivory)
                    .accessibilityLabel(recordHUDText)
                    .lineLimit(1).minimumScaleFactor(0.85)
                if let target=session.game.nextRank { Text("次：\(target.1) \(target.0)枚").font(.system(size:10,weight:.semibold)).foregroundStyle(Ink.ivory) }
            }.padding(10).background(Ink.sumi.opacity(0.82),in:RoundedRectangle(cornerRadius:11)).allowsHitTesting(false)
            Spacer(minLength:5)
            HStack(alignment:.firstTextBaseline,spacing:3){
                Text("\(session.game.score)").font(.system(size:49,weight:.black,design:.rounded)).monospacedDigit()
                Text("枚").font(.system(size:14,weight:.heavy))
            }.foregroundStyle(Ink.ivory).shadow(color:.black.opacity(0.8),radius:2,y:2).accessibilityLabel("\(session.game.score) 枚").allowsHitTesting(false)
            Spacer(minLength:5)
            Button { session.pause() } label:{Image(systemName:"pause.fill").font(.system(size:18,weight:.black)).frame(width:46,height:46).foregroundStyle(Ink.ivory).background(Ink.sumi.opacity(0.84),in:Circle()).overlay(Circle().strokeBorder(Ink.gold,lineWidth:1))}
                .accessibilityLabel("一時停止")
        }
        .opacity(session.game.mode == .result ? 0 : 1)
        .allowsHitTesting(session.game.mode == .playing)
        .accessibilityHidden(session.game.mode == .result)
    }
    private var recordHUDText:String {
        if session.watchingReplay {return "REPLAY"}
        if session.celebratingRecord {
            return session.activeDay != nil ? "日替わり新記録！" : "自己新記録！"
        }
        if let remaining=session.recordRemaining {
            return session.activeDay != nil ? "日替り あと\(remaining)枚" : "新記録まで \(remaining)枚"
        }
        return session.activeDay != nil ? "日替わり \(session.displayedBest)枚" : "最高 \(session.best)枚"
    }
    private var gameplayHint: some View {
        VStack(spacing:6) {
            if session.game.fanWarning {
                Label("扇子が来る！ 飛び越えよう",systemImage:"exclamationmark.triangle.fill")
                    .font(.system(size:14,weight:.black)).foregroundStyle(Ink.sumi)
                    .padding(.horizontal,14).padding(.vertical,8).background(Ink.gold,in:Capsule())
            } else if session.game.isPracticing {
                let ready=session.game.timingReady
                Text(ready ? "今！タップ" : "練習 \(session.game.score+1)/3 · 座布団を待つ")
                    .font(.system(size:15,weight:.black)).foregroundStyle(ready ? Ink.sumi : Ink.ivory)
                    .padding(.horizontal,14).padding(.vertical,8)
                    .background(ready ? Ink.gold : Ink.sumi.opacity(0.85),in:Capsule())
            }
            if let n=session.game.notice {
                Text(n.text).font(.system(size:n.important ? 17 : 14,weight:.black,design:.rounded))
                    .foregroundStyle(n.text.hasPrefix("お見事") ? Ink.gold : Ink.ivory).padding(.horizontal,13).padding(.vertical,6)
                    .background(Ink.sumi.opacity(0.88),in:Capsule())
            } else if session.game.chain>1 {
                Text("お見事 ×\(session.game.chain)").font(.caption.weight(.heavy)).foregroundStyle(Ink.gold)
                    .padding(6).background(Ink.sumi,in:Capsule())
            }
        }.frame(maxWidth:.infinity).accessibilityElement(children:.combine)
    }
    private var result: some View {
        ZStack {
            Ink.sumi.opacity(0.73).ignoresSafeArea()
            VStack(spacing:10) {
                Text(session.watchingReplay ? "REPLAY 終了" : session.record ? "最高記録更新" : session.activeDay != nil ? "日替わりの一席" : "本日の一席").font(.system(size:13,weight:.heavy,design:.serif)).tracking(4).foregroundStyle(Ink.vermilion)
                Text(session.game.reason?.rawValue ?? "一席終了").font(.system(size:14,weight:.medium)).foregroundStyle(Ink.sumi.opacity(0.8))
                if !session.game.failureHint.isEmpty { Text(session.game.failureHint).font(.system(size:12,weight:.semibold)).foregroundStyle(Ink.sumi) }
                HStack(alignment:.firstTextBaseline,spacing:4) {Text("\(session.game.score)").font(.system(size:75,weight:.black,design:.rounded)).monospacedDigit();Text("枚").font(.system(size:22,weight:.black,design:.serif))}.foregroundStyle(Ink.vermilion)
                Text(Game.rank(session.game.score)).font(.system(size:32,weight:.black,design:.serif)).foregroundStyle(Ink.sumi)
                Rectangle().fill(Ink.sumi.opacity(0.14)).frame(height:1).padding(.vertical,6)
                HStack{metric("お見事",session.game.perfectCount);Spacer();metric("最大連続",session.game.bestChain);Spacer();metric("最高",session.displayedBest)}
                if let target=session.game.nextRank { Text("次の目標：\(target.1)まであと\(target.0-session.game.score)枚").font(.caption.weight(.bold)).foregroundStyle(Ink.sumi) }
                if let day=session.activeDay {Text(day.day+" · 日本時間").font(.caption2).foregroundStyle(Ink.sumi)}
                if session.watchingReplay {
                    primary("もう一度見る",icon:"arrow.counterclockwise",action:session.replay)
                } else {
                    primary("もう一席",icon:"arrow.counterclockwise",action:session.retry)
                    if session.lastReplay != nil {
                        Button("REPLAY",action:session.replay).font(.system(size:13,weight:.black)).foregroundStyle(Ink.vermilion).frame(minHeight:36)
                    }
                }
                Button("寄席へ戻る",action:session.home).font(.system(size:14,weight:.bold)).foregroundStyle(Ink.sumi).frame(minHeight:44)
            }.padding(24).frame(maxWidth:330).background(Ink.ivory,in:RoundedRectangle(cornerRadius:24)).overlay(RoundedRectangle(cornerRadius:24).strokeBorder(Ink.gold,lineWidth:2)).padding(16)
        }
    }
    private func metric(_ label:String,_ value:Int)->some View {
        VStack(spacing:4){Text(label).font(.system(size:11,weight:.bold));Text("\(value)").font(.system(size:25,weight:.black,design:.rounded)).monospacedDigit()}.foregroundStyle(Ink.sumi)
    }
    private var pauseOverlay: some View {
        ZStack {
            Ink.sumi.opacity(0.80).ignoresSafeArea()
            VStack(spacing:14){
                Text("中入り").font(.system(size:39,weight:.black,design:.serif)).foregroundStyle(Ink.ivory)
                Text(session.replayMismatch ? "記録を再現できませんでした" : "一息つきましょう").font(.callout).foregroundStyle(Ink.gold)
                primary(session.replayMismatch ? "寄席へ戻る" : "つづける",icon:"play.fill",action:session.resume)
                Toggle("効果音",isOn:$session.sound).tint(Ink.vermilion)
                Toggle("触覚",isOn:$session.haptics).tint(Ink.vermilion)
                Button("寄席へ戻る（この一席を終了）",action:session.home).font(.footnote.weight(.semibold)).frame(minHeight:44)
            }.padding(26).frame(maxWidth:320).foregroundStyle(Ink.ivory).background(Ink.indigo,in:RoundedRectangle(cornerRadius:25)).overlay(RoundedRectangle(cornerRadius:25).strokeBorder(Ink.gold)).padding()
        }
    }
    private var tutorialSheet: some View {
        VStack(alignment:.leading,spacing:15) {
            Text("一席の遊び方").font(.system(size:28,weight:.black,design:.serif)).foregroundStyle(Ink.gold)
            Label("画面をタップして跳び、座布団に乗る。",systemImage:"square.stack.3d.up.fill")
            Label("5枚目から扇子が登場。触れずに飛び越える。",systemImage:"wind")
            Label("中央に着地すると「お見事！」。積み重ねて空へ。",systemImage:"sparkles")
            Spacer()
            primary("練習する",icon:"play.fill"){tutorial=false;session.practice()}
            Button("閉じる"){tutorial=false}.frame(maxWidth:.infinity,minHeight:44)
        }.padding(28).foregroundStyle(Ink.ivory).frame(maxWidth:.infinity,maxHeight:.infinity).background(Ink.indigo)
    }
    private var rankSheet: some View {
        VStack(alignment:.leading,spacing:12) {
            Text("昇段の道").font(.system(size:28,weight:.black,design:.serif)).foregroundStyle(Ink.gold)
            Text("通常の最高記録で段位が決まります。").font(.footnote)
            ScrollView {
                VStack(spacing:8) {
                    ForEach(Game.ranks.indices,id:\.self) { index in
                        let rank=Game.ranks[index]
                        HStack {
                            Image(systemName:session.best>=rank.0 ? "checkmark.seal.fill":"lock")
                            Text(rank.1).font(.system(.body,design:.serif).weight(.bold))
                            Spacer()
                            Text("\(rank.0)枚").monospacedDigit()
                        }.foregroundStyle(session.best>=rank.0 ? Ink.ivory : Ink.ivory.opacity(0.5))
                         .padding(12).background(Ink.sumi.opacity(0.7),in:RoundedRectangle(cornerRadius:8))
                    }
                }
            }
            primary("閉じる",icon:"checkmark"){ranks=false}
        }.padding(24).foregroundStyle(Ink.ivory).frame(maxWidth:.infinity,maxHeight:.infinity).background(Ink.indigo)
    }
    private var settingsSheet: some View {
        VStack(alignment:.leading,spacing:18) {
            Text("寄席の設定").font(.system(size:28,weight:.black,design:.serif)).foregroundStyle(Ink.gold)
            Toggle("効果音",isOn:$session.sound).tint(Ink.vermilion)
            Toggle("触覚フィードバック",isOn:$session.haptics).tint(Ink.vermilion)
            Text("記録は端末内に保存されます。ネット接続は不要です。").font(.footnote).foregroundStyle(Ink.ivory.opacity(0.8))
            Spacer()
            primary("閉じる",icon:"checkmark"){settings=false}
        }.padding(28).foregroundStyle(Ink.ivory).frame(maxWidth:.infinity,maxHeight:.infinity).background(Ink.indigo)
    }
    private func primary(_ label:String,icon:String,action:@escaping()->Void)->some View {
        Button(action:action) {
            HStack(spacing:12){Image(systemName:icon).font(.system(size:19,weight:.black));Text(label).font(.system(size:22,weight:.black,design:.serif))}
                .foregroundStyle(Ink.ivory).frame(maxWidth:.infinity,minHeight:58).background(Ink.vermilion,in:RoundedRectangle(cornerRadius:14)).overlay(RoundedRectangle(cornerRadius:14).strokeBorder(Ink.gold,lineWidth:1.5)).shadow(color:Ink.sumi.opacity(0.35),radius:0,y:4)
        }.buttonStyle(PressStyle())
    }
}
struct PressStyle:ButtonStyle {
    func makeBody(configuration:Configuration)->some View {
        configuration.label.scaleEffect(configuration.isPressed ? 0.96:1).opacity(configuration.isPressed ? 0.9:1).animation(.easeOut(duration:0.09),value:configuration.isPressed)
    }
}

private struct JumpSurface: UIViewRepresentable {
    let action: () -> Void
    func makeUIView(context: Context) -> JumpView {
        let view=JumpView();view.backgroundColor = .clear
        view.isMultipleTouchEnabled=false;view.action=action
        view.isAccessibilityElement=true;view.accessibilityLabel="ジャンプ";view.accessibilityTraits = .button
        return view
    }
    func updateUIView(_ uiView: JumpView, context: Context) { uiView.action=action }
    final class JumpView: UIView {
        var action: (() -> Void)?
        override func accessibilityActivate() -> Bool { action?(); return true }
        override func touchesBegan(_ touches:Set<UITouch>,with event:UIEvent?) {
            super.touchesBegan(touches,with:event);if !touches.isEmpty {action?()}
        }
    }
}
