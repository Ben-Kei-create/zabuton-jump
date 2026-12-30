import SwiftUI

@main struct ZabutonJumpApp: App {
    var body: some Scene { WindowGroup { MainView().preferredColorScheme(.dark) } }
}

struct MainView: View {
    @StateObject private var session = Session()
    @Environment(\.scenePhase) private var phase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var tutorial=false
    @State private var settings=false

    var body: some View {
        GeometryReader { geometry in
            let width=min(geometry.size.width,geometry.size.height*0.75)
            ZStack {
                Ink.sumi.ignoresSafeArea()
                ZStack {
                    if session.game.mode == .title { home }
                    else {
                        StageArt(game:session.game,reducedMotion:reduceMotion)
                            .contentShape(Rectangle()).onTapGesture { session.jump() }
                        VStack(spacing:0) {
                            HUD
                            Spacer()
                            if session.game.mode == .playing && !session.isPaused {
                                Button { session.jump() } label: {
                                    HStack(spacing:12) {
                                        Image(systemName:"arrow.up").font(.system(size:22,weight:.black))
                                        Text("とぶ").font(.system(size:26,weight:.black,design:.rounded))
                                    }.foregroundStyle(Ink.sumi)
                                        .padding(.horizontal,42).frame(minHeight:65)
                                        .background(Ink.gold,in:Capsule())
                                        .overlay(Capsule().strokeBorder(Ink.ivory,lineWidth:1.5))
                                        .shadow(color:Ink.sumi.opacity(0.48),radius:0,x:0,y:5)
                                }.buttonStyle(PressStyle()).accessibilityHint("座布団に着地し、扇子を飛び越えます")
                                Text("画面のどこをタップしてもジャンプ").font(.caption2.weight(.semibold)).foregroundStyle(Ink.ivory).padding(.top,9)
                            }
                        }.padding(.horizontal,16).padding(.top,max(50,geometry.safeAreaInsets.top+8)).padding(.bottom,max(28,geometry.safeAreaInsets.bottom+12))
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
        .onChange(of:phase){_,new in if new != .active {session.pause()}}
        .sheet(isPresented:$tutorial){tutorialSheet.presentationDetents([.medium,.large])}
        .sheet(isPresented:$settings){settingsSheet.presentationDetents([.medium])}
    }

    private var home: some View {
        GeometryReader { proxy in
            VStack(spacing:0) {
                HStack {
                    HStack(spacing:6) { Image(systemName:"sparkle").font(.caption);Text("寄席遊戯").font(.caption.weight(.heavy)).tracking(3) }
                    Spacer()
                    Button {settings=true} label:{Image(systemName:"gearshape").font(.system(size:19,weight:.semibold)).frame(width:44,height:44).background(.white.opacity(0.07),in:Circle()).overlay(Circle().strokeBorder(Ink.gold.opacity(0.4)))}
                        .accessibilityLabel("設定")
                }.foregroundStyle(Ink.gold)
                Spacer(minLength:8)
                Text("Z A B U T O N   J U M P").font(.system(size:10,weight:.heavy,design:.monospaced)).tracking(1.4).foregroundStyle(Ink.gold)
                Text("座布団").font(.system(size:min(55,proxy.size.width*0.145),weight:.black,design:.serif)).tracking(1.5)
                Text("ジャンプ").font(.system(size:min(48,proxy.size.width*0.125),weight:.black,design:.serif)).tracking(2)
                Image("Hero").resizable().scaledToFit()
                    .frame(maxHeight:max(140,min(proxy.size.height*0.39,340)))
                    .clipShape(RoundedRectangle(cornerRadius:18))
                    .overlay(RoundedRectangle(cornerRadius:18).strokeBorder(Ink.gold.opacity(0.8),lineWidth:1.5))
                    .padding(.horizontal,12).padding(.top,14)
                    .accessibilityHidden(true)
                HStack(spacing:9){
                    VStack(alignment:.leading,spacing:2){
                        Text("最高記録").font(.system(size:10,weight:.bold)).tracking(1.7).foregroundStyle(Ink.gold)
                        HStack(alignment:.firstTextBaseline,spacing:3){Text("\(session.best)").font(.system(size:35,weight:.black,design:.rounded)).monospacedDigit();Text("枚").font(.caption.weight(.bold))}
                    }
                    Spacer()
                    Text(Game.rank(session.best)).font(.system(size:15,weight:.black,design:.serif)).padding(.horizontal,15).padding(.vertical,9).background(Ink.vermilion.opacity(0.88),in:Capsule())
                }.padding(.horizontal,14).padding(.vertical,10).background(.white.opacity(0.055),in:RoundedRectangle(cornerRadius:12)).padding(.top,16)
                Spacer(minLength:10)
                primary("はじめる",icon:"play.fill",action:session.begin)
                Button {tutorial=true} label:{ Text("遊び方").font(.system(size:14,weight:.bold)).foregroundStyle(Ink.gold).frame(maxWidth:.infinity,minHeight:40) }
                Text("ひと跳び、ひと笑い。").font(.system(size:10,weight:.medium,design:.serif)).foregroundStyle(Ink.ivory.opacity(0.6))
            }
            .foregroundStyle(Ink.ivory)
            .padding(.horizontal,24).padding(.top,max(48,proxy.safeAreaInsets.top+15)).padding(.bottom,max(30,proxy.safeAreaInsets.bottom+14))
            .frame(maxWidth:.infinity,maxHeight:.infinity)
            .background(LinearGradient(colors:[Ink.sumi,Ink.indigo,Ink.sumi],startPoint:.topLeading,endPoint:.bottomTrailing))
        }
    }
    private var HUD: some View {
        HStack(alignment:.top) {
            VStack(alignment:.leading,spacing:1) {
                Text(Game.zone(session.game.score)).font(.system(size:12,weight:.heavy,design:.serif)).tracking(2).foregroundStyle(Ink.gold)
                Text("最高 \(session.best)枚").font(.system(size:11,weight:.semibold)).foregroundStyle(Ink.ivory)
            }.padding(10).background(Ink.sumi.opacity(0.82),in:RoundedRectangle(cornerRadius:11))
            Spacer(minLength:5)
            HStack(alignment:.firstTextBaseline,spacing:3){
                Text("\(session.game.score)").font(.system(size:49,weight:.black,design:.rounded)).monospacedDigit()
                Text("枚").font(.system(size:14,weight:.heavy))
            }.foregroundStyle(Ink.ivory).shadow(color:.black.opacity(0.8),radius:2,y:2).accessibilityLabel("\(session.game.score) 枚")
            Spacer(minLength:5)
            Button { session.pause() } label:{Image(systemName:"pause.fill").font(.system(size:18,weight:.black)).frame(width:46,height:46).foregroundStyle(Ink.ivory).background(Ink.sumi.opacity(0.84),in:Circle()).overlay(Circle().strokeBorder(Ink.gold,lineWidth:1))}
                .accessibilityLabel("一時停止")
        }
        .opacity(session.game.mode == .result ? 0 : 1)
    }
    private var result: some View {
        ZStack {
            Ink.sumi.opacity(0.73).ignoresSafeArea()
            VStack(spacing:10) {
                Text(session.record ? "最高記録更新" : "本日の一席").font(.system(size:13,weight:.heavy,design:.serif)).tracking(4).foregroundStyle(Ink.vermilion)
                Text(session.game.reason?.rawValue ?? "一席終了").font(.system(size:14,weight:.medium)).foregroundStyle(Ink.sumi.opacity(0.8))
                HStack(alignment:.firstTextBaseline,spacing:4) {Text("\(session.game.score)").font(.system(size:75,weight:.black,design:.rounded)).monospacedDigit();Text("枚").font(.system(size:22,weight:.black,design:.serif))}.foregroundStyle(Ink.vermilion)
                Text(Game.rank(session.game.score)).font(.system(size:32,weight:.black,design:.serif)).foregroundStyle(Ink.sumi)
                Rectangle().fill(Ink.sumi.opacity(0.14)).frame(height:1).padding(.vertical,6)
                HStack{metric("お見事",session.game.perfectCount);Spacer();metric("扇子回避",session.game.dodgedCount);Spacer();metric("最高",session.best)}
                primary("もう一席",icon:"arrow.counterclockwise",action:session.begin)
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
                Text("一息つきましょう").font(.callout).foregroundStyle(Ink.gold)
                primary("つづける",icon:"play.fill",action:session.resume)
                Toggle("効果音",isOn:$session.sound).tint(Ink.vermilion)
                Toggle("触覚",isOn:$session.haptics).tint(Ink.vermilion)
                Button("寄席へ戻る（この一席を終了）",action:session.home).font(.footnote.weight(.semibold)).frame(minHeight:44)
            }.padding(26).frame(maxWidth:320).foregroundStyle(Ink.ivory).background(Ink.indigo,in:RoundedRectangle(cornerRadius:25)).overlay(RoundedRectangle(cornerRadius:25).strokeBorder(Ink.gold)).padding()
        }
    }
    private var tutorialSheet: some View {
        VStack(alignment:.leading,spacing:15) {
            Text("一席の遊び方").font(.system(size:28,weight:.black,design:.serif)).foregroundStyle(Ink.gold)
            Label("左右から座布団。タイミングよく跳んで乗る。",systemImage:"square.stack.3d.up.fill")
            Label("5枚目から扇子が登場。触れずに飛び越える。",systemImage:"wind")
            Label("中央に着地すると「お見事！」。積み重ねて空へ。",systemImage:"sparkles")
            Spacer()
            primary("わかった",icon:"checkmark"){tutorial=false}
        }.padding(28).foregroundStyle(Ink.ivory).frame(maxWidth:.infinity,maxHeight:.infinity).background(Ink.indigo)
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
