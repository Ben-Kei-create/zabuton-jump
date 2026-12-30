import SwiftUI

enum Ink {
    static let sumi = Color(red: 0.12, green: 0.09, blue: 0.15)
    static let ivory = Color(red: 0.99, green: 0.93, blue: 0.79)
    static let gold = Color(red: 0.95, green: 0.72, blue: 0.35)
    static let vermilion = Color(red: 0.75, green: 0.18, blue: 0.22)
    static let indigo = Color(red: 0.09, green: 0.17, blue: 0.29)
    static func color(_ hex: UInt32) -> Color { Color(red: Double((hex >> 16) & 255)/255, green: Double((hex >> 8)&255)/255, blue: Double(hex&255)/255) }
}

struct StageArt: View {
    let game: Game
    let reducedMotion: Bool
    var body: some View {
        Canvas { original, size in
            guard size.width > 0, size.height > 0 else { return }
            let scale = size.width / 360, h = size.height / scale
            var c = original
            c.scaleBy(x: scale, y: scale)
            let ground = h - max(118, min(170, h * 0.24))
            let camera = game.camera
            func y(_ value: Double) -> CGFloat { ground - CGFloat(value - camera) }
            drawWorld(&c, height: h, ground: y(0), score: game.score, camera: camera)
            var objects = c
            objects.translateBy(x: 180, y: 0)
            for (i, p) in game.pads.enumerated() {
                let py = y(Double(i)*20)
                if py > -30 && py < h + 30 { cushion(&objects, x: CGFloat(p.x), y: py, color: p.color) }
            }
            if let p = game.incoming {
                if p.kind == .fan { fan(&objects, x: CGFloat(p.x), y: y(game.top) - 23, angle: reducedMotion ? 0 : game.time * 10) }
                else {
                    cushion(&objects, x: CGFloat(p.x), y: y(game.top), color: p.color)
                    let d: CGFloat = p.velocity > 0 ? -1 : 1
                    for i in 0..<2 {
                        let yy = y(game.top) - CGFloat(6 + i*7), xx = CGFloat(p.x) + d*64
                        stroke(&objects, line([(xx,yy),(xx+d*CGFloat(19+i*8),yy)]), Ink.ivory.opacity(0.8), 2.2)
                    }
                }
            }
            performer(&objects, x: CGFloat(game.x), y: y(game.y), air: game.airborne, squish: reducedMotion ? 0 : game.squash, rotation: reducedMotion ? 0 : game.rotation, lost: game.mode == .lost)
            if let n = game.notice {
                let yy = max(130, y(game.top)-155)
                let label = Text(n.text).font(.system(size: n.important ? 33 : 23, weight: .black, design: .rounded)).foregroundColor(Ink.ivory)
                let alpha = min(1, n.life * 4)
                var layer = c; layer.opacity = alpha
                let w: CGFloat = n.important ? 194 : 230
                fill(&layer, Path(roundedRect: CGRect(x: (360-w)/2,y:yy-26,width:w,height:52),cornerRadius: 26), Ink.vermilion.opacity(0.9))
                stroke(&layer, Path(roundedRect: CGRect(x:(360-w)/2,y:yy-26,width:w,height:52),cornerRadius:26), Ink.gold, 1.5)
                layer.draw(label, at: CGPoint(x:180,y:yy))
            }
        }
        .accessibilityHidden(true)
    }

    private func drawWorld(_ c: inout GraphicsContext, height h: CGFloat, ground: CGFloat, score: Int, camera: Double) {
        let world: (UInt32,UInt32)
        switch score {
        case 0..<30: world = (0xB6D6CA,0xFADEAD)
        case 30..<50: world = (0x3B88AD,0xE8F0DC)
        case 50..<80: world = (0x79416E,0xF8B46F)
        case 80..<120: world = (0x111931,0x4C466C)
        case 120..<160: world = (0x060D23,0x263953)
        case 160..<200: world = (0x241C49,0x7B3E7B)
        case 200..<250: world = (0xCE8B9E,0xFCECC9)
        default: world = (0xAC4C36,0xF4CF76)
        }
        let rect = Path(CGRect(x:0,y:0,width:360,height:h))
        c.fill(rect, with: .linearGradient(Gradient(colors:[Ink.color(world.0),Ink.color(world.1)]),startPoint:.zero,endPoint:CGPoint(x:0,y:h)))
        // Deliberately subtle woodblock grain; fixed positions avoid distracting flicker.
        for i in 0..<170 {
            let x = CGFloat((i*127+31)%360), y = CGFloat((i*251+73)%max(1,Int(h)))
            fill(&c, Path(ellipseIn:CGRect(x:x,y:y,width:1.5,height:1.5)), Ink.ivory.opacity(0.12))
        }
        if score >= 80 && score < 200 {
            for i in 0..<78 {
                let x = CGFloat((i*193+18)%360), yy = CGFloat((Double(i*151)+camera*0.14).truncatingRemainder(dividingBy:Double(h)))
                let r: CGFloat = i%8 == 0 ? 2.2 : 0.8
                fill(&c, Path(ellipseIn:CGRect(x:x,y:yy,width:r*2,height:r*2)), Ink.ivory.opacity(i%8 == 0 ? 0.9 : 0.45))
            }
            let mx: CGFloat = 276, my: CGFloat = 190
            fill(&c, Path(ellipseIn:CGRect(x:mx-44,y:my-44,width:88,height:88)), Ink.gold.opacity(0.95))
            if score >= 120 { stroke(&c, Path(ellipseIn:CGRect(x:mx-68,y:my-15,width:136,height:30)), Ink.ivory.opacity(0.7), 2.2) }
        } else if score >= 30 {
            let sunY = h * 0.33
            fill(&c, Path(ellipseIn:CGRect(x:41,y:sunY-56,width:112,height:112)), Ink.color(0xEAA550).opacity(0.82))
            if score < 80 {
                let p = polygon([(0,h*0.75),(74,h*0.73),(156,h*0.39),(190,h*0.39),(289,h*0.73),(360,h*0.72),(360,h),(0,h)])
                fill(&c,p,Ink.color(0x46556D).opacity(0.73))
                fill(&c,polygon([(156,h*0.39),(190,h*0.39),(217,h*0.49),(199,h*0.47),(181,h*0.50),(168,h*0.46),(141,h*0.49)]),Ink.ivory.opacity(0.78))
            }
        }
        // Layered stylised cloud bands, offset by height, in the print tradition.
        for i in 0..<5 {
            let xx = CGFloat((i*147+11)%390)-80
            let yy = CGFloat((Double(i*149)+camera*0.18).truncatingRemainder(dividingBy:Double(h)+140))-70
            cloud(&c, x:xx,y:yy,scale:0.7+CGFloat(i%3)*0.22, color:Ink.ivory.opacity(score >= 80 && score < 200 ? 0.13 : 0.56))
        }
        // The scenery leaves the theatre as the stack climbs.
        let roof = ground - 470
        if roof < h {
            fill(&c, Path(CGRect(x:0,y:roof,width:360,height:max(0,h-roof))), Ink.color(0x532432))
            for i in 0..<9 { fill(&c,Path(CGRect(x:CGFloat(i*45),y:roof,width:6,height:max(0,h-roof))),Ink.sumi.opacity(0.35)) }
            let screenY = ground - 224
            for i in 0..<4 {
                let x = 33+CGFloat(i)*73
                let p = polygon([(x,screenY+CGFloat(i%2)*10),(x+73,screenY+CGFloat((i+1)%2)*10),(x+73,ground),(x,ground)])
                c.fill(p,with:.linearGradient(Gradient(colors:[Ink.color(i%2 == 0 ? 0xF7D78C:0xD49A47),Ink.color(0xA7662C)]),startPoint:CGPoint(x:x,y:screenY),endPoint:CGPoint(x:x+73,y:ground)))
                stroke(&c,p,Ink.sumi,2)
                cloud(&c,x:x+9,y:screenY+65+CGFloat(i%2)*20,scale:0.5,color:Ink.ivory.opacity(0.28))
            }
            // Stage roof and scalloped drapery.
            let roofPath = polygon([(-5,roof+28),(0,roof+6),(72,roof-4),(180,roof-36),(288,roof-4),(360,roof+6),(365,roof+28)])
            fillStroke(&c,roofPath,Ink.indigo,Ink.sumi,3)
            stroke(&c,line([(4,roof+20),(180,roof-21),(356,roof+20)]),Ink.gold.opacity(0.75),1.6)
            for i in 0..<5 { lantern(&c,x:36+72*CGFloat(i),y:ground-360,color:i%2==0 ? Ink.vermilion : Ink.ivory) }
        }
        if ground < h {
            let p = Path(CGRect(x:0,y:ground,width:360,height:max(0,h-ground)))
            c.fill(p,with:.linearGradient(Gradient(colors:[Ink.color(0xC79252),Ink.color(0x74452E)]),startPoint:CGPoint(x:0,y:ground),endPoint:CGPoint(x:0,y:h)))
            for i in 0..<12 { stroke(&c,line([(0,ground+CGFloat(i*24)),(360,ground+CGFloat(i*24))]),Ink.sumi.opacity(0.18),1.3) }
            stroke(&c,line([(0,ground),(360,ground)]),Ink.sumi,3)
        }
        // Framing like the edges of a Japanese theatre print.
        fill(&c,Path(CGRect(x:0,y:0,width:5,height:h)),Ink.sumi.opacity(0.75))
        fill(&c,Path(CGRect(x:355,y:0,width:5,height:h)),Ink.sumi.opacity(0.75))
    }

    private func cushion(_ c: inout GraphicsContext, x: CGFloat, y: CGFloat, color: Int) {
        let swatches: [UInt32] = [0x754F8C,0x286F8D,0xB83E44,0x407A64,0xCC8436]
        let base = Ink.color(swatches[color % swatches.count])
        let p = Path { p in
            p.move(to:CGPoint(x:x-48,y:y-18)); p.addQuadCurve(to:CGPoint(x:x+48,y:y-18),control:CGPoint(x:x,y:y-25))
            p.addQuadCurve(to:CGPoint(x:x+48,y:y-2),control:CGPoint(x:x+58,y:y-10))
            p.addQuadCurve(to:CGPoint(x:x-48,y:y-2),control:CGPoint(x:x,y:y+3))
            p.addQuadCurve(to:CGPoint(x:x-48,y:y-18),control:CGPoint(x:x-58,y:y-10)); p.closeSubpath()
        }
        c.fill(p,with:.linearGradient(Gradient(colors:[base,base,Ink.sumi.opacity(0.9)]),startPoint:CGPoint(x:x,y:y-22),endPoint:CGPoint(x:x,y:y+7)))
        stroke(&c,p,Ink.sumi,1.8)
        stroke(&c,line([(x-45,y-7),(x+45,y-7)]),Ink.gold.opacity(0.78),0.8)
        for i in -3...3 {
            let xx = x+CGFloat(i*13)
            let d = polygon([(xx,y-17),(xx+4,y-13),(xx,y-9),(xx-4,y-13)])
            stroke(&c,d,Ink.ivory.opacity(0.62),0.7)
        }
        for s in [CGFloat(-1), CGFloat(1)] {
            stroke(&c,line([(x+s*49,y-14),(x+s*56,y-7),(x+s*59,y-5)]),Ink.gold,2.3)
        }
    }

    private func performer(_ c: inout GraphicsContext, x: CGFloat, y: CGFloat, air: Bool, squish: Double, rotation: Double, lost: Bool) {
        var m = c; m.translateBy(x:x,y:y); m.rotate(by:.radians(rotation)); m.scaleBy(x:1+CGFloat(squish)*0.28,y:1-CGFloat(squish)*0.28)
        let skin=Ink.color(0xF5C798), kimono=Ink.color(0x225A78), dark=Ink.color(0x193643)
        let shadow = Path(ellipseIn:CGRect(x:-31,y:-4,width:62,height:9)); fill(&m,shadow,Ink.sumi.opacity(0.28))
        for s in [CGFloat(-1), CGFloat(1)] {
            let sleeve = air ? polygon([(s*10,-43),(s*37,-62),(s*44,-42),(s*21,-19)]) : polygon([(s*11,-44),(s*33,-28),(s*27,-5),(s*9,-10)])
            fillStroke(&m,sleeve,dark,Ink.sumi,2)
            circle(&m,x:air ? s*41 : s*16,y:air ? -56 : -10,r:6,fill:skin,outline:Ink.sumi)
        }
        let robe=Path { p in p.move(to:CGPoint(x:-13,y:-50));p.addLine(to:CGPoint(x:13,y:-50));p.addQuadCurve(to:CGPoint(x:34,y:-4),control:CGPoint(x:22,y:-17));p.addQuadCurve(to:CGPoint(x:-34,y:-4),control:CGPoint(x:0,y:3));p.addQuadCurve(to:CGPoint(x:-13,y:-50),control:CGPoint(x:-22,y:-17));p.closeSubpath() }
        m.fill(robe,with:.linearGradient(Gradient(colors:[kimono,dark]),startPoint:CGPoint(x:-25,y:-50),endPoint:CGPoint(x:27,y:0)))
        stroke(&m,robe,Ink.sumi,2.4)
        fillStroke(&m,polygon([(-9,-50),(8,-50),(0,-29)]),Ink.ivory,Ink.sumi,1.3)
        fillStroke(&m,Path(roundedRect:CGRect(x:-18,y:-26,width:36,height:9),cornerRadius:2),Ink.gold,Ink.sumi,1)
        for i in -2...2 { stroke(&m,line([(CGFloat(i)*8,-16),(CGFloat(i)*11,-4)]),Ink.ivory.opacity(0.23),0.8) }
        if air { for dx in [CGFloat(-12), CGFloat(12)] { fillStroke(&m,Path(roundedRect:CGRect(x:dx-6,y:-5,width:13,height:10),cornerRadius:4),Ink.ivory,Ink.sumi,1.4) } }
        circle(&m,x:0,y:-67,r:22.5,fill:skin,outline:Ink.sumi)
        let hair=Path { p in p.move(to:CGPoint(x:-22,y:-69));p.addQuadCurve(to:CGPoint(x:22,y:-69),control:CGPoint(x:0,y:-108));p.addQuadCurve(to:CGPoint(x:0,y:-79),control:CGPoint(x:13,y:-82));p.addQuadCurve(to:CGPoint(x:-22,y:-69),control:CGPoint(x:-13,y:-82));p.closeSubpath() }
        fillStroke(&m,hair,Ink.sumi,Ink.sumi,1.2)
        for s in [CGFloat(-1), CGFloat(1)] {
            circle(&m,x:s*14,y:-58,r:4,fill:Ink.vermilion.opacity(0.35))
            if lost {
                stroke(&m,line([(s*8-3,-70),(s*8+3,-64)]),Ink.sumi,2);stroke(&m,line([(s*8+3,-70),(s*8-3,-64)]),Ink.sumi,2)
            } else if air { stroke(&m,Path { p in p.move(to:CGPoint(x:s*8-4,y:-65));p.addQuadCurve(to:CGPoint(x:s*8+4,y:-65),control:CGPoint(x:s*8,y:-73)) },Ink.sumi,2) }
            else { circle(&m,x:s*8+((game.incoming?.x ?? 0) > 0 ? 1.3 : -1.3),y:-67,r:2.4,fill:Ink.sumi) }
        }
        if lost || air { fillStroke(&m,Path(ellipseIn:CGRect(x:-4.5,y:-58,width:9,height:7)),Ink.vermilion,Ink.sumi,1.2) }
        else { stroke(&m,Path { p in p.move(to:CGPoint(x:-5,y:-58));p.addQuadCurve(to:CGPoint(x:5,y:-58),control:CGPoint(x:0,y:-52)) },Ink.sumi,1.5) }
        if air && !lost { fan(&m,x:48,y:-65,angle:0.5,glow:false,scale:0.5) }
    }
    private func fan(_ c: inout GraphicsContext,x:CGFloat,y:CGFloat,angle:Double,glow:Bool=true,scale:CGFloat=1) {
        var f=c;f.translateBy(x:x,y:y);f.scaleBy(x:scale,y:scale)
        if glow { circle(&f,x:0,y:0,r:27,fill:Ink.gold.opacity(0.4));stroke(&f,Path(ellipseIn:CGRect(x:-26,y:-26,width:52,height:52)),Ink.gold.opacity(0.8),1.4) }
        f.rotate(by:.radians(angle));f.translateBy(x:0,y:16)
        for i in 0..<8 {
            let a = -2.63 + Double(i)*0.235, b = a+0.235
            let p=Path { p in p.move(to:.zero);p.addArc(center:.zero,radius:34,startAngle:.radians(a),endAngle:.radians(b),clockwise:false);p.closeSubpath() }
            fillStroke(&f,p,i%2==0 ? Ink.vermilion:Ink.gold,Ink.sumi,0.9)
        }
        circle(&f,x:0,y:0,r:3,fill:Ink.ivory,outline:Ink.sumi)
    }
    private func lantern(_ c: inout GraphicsContext,x:CGFloat,y:CGFloat,color:Color) {
        stroke(&c,line([(x,y-65),(x,y-24)]),Ink.gold,1.4)
        let rect=CGRect(x:x-17,y:y-23,width:34,height:46)
        fillStroke(&c,Path(ellipseIn:rect),color,Ink.sumi,1.6)
        for d in [-14,-7,0,7,14] { stroke(&c,line([(x-13,y+CGFloat(d)),(x+13,y+CGFloat(d))]),Ink.sumi.opacity(0.3),0.8) }
        fill(&c,Path(CGRect(x:x-9,y:y-25,width:18,height:5)),Ink.sumi)
        fill(&c,Path(CGRect(x:x-9,y:y+20,width:18,height:5)),Ink.sumi)
    }
    private func cloud(_ c: inout GraphicsContext,x:CGFloat,y:CGFloat,scale:CGFloat,color:Color) {
        var q=c;q.translateBy(x:x,y:y);q.scaleBy(x:scale,y:scale)
        let p=Path { p in p.move(to:CGPoint(x:0,y:11));p.addQuadCurve(to:CGPoint(x:25,y:0),control:CGPoint(x:4,y:-5));p.addQuadCurve(to:CGPoint(x:62,y:0),control:CGPoint(x:43,y:-26));p.addQuadCurve(to:CGPoint(x:100,y:10),control:CGPoint(x:85,y:-16));p.addQuadCurve(to:CGPoint(x:135,y:20),control:CGPoint(x:137,y:5));p.addLine(to:CGPoint(x:13,y:20));p.addQuadCurve(to:CGPoint(x:0,y:11),control:CGPoint(x:-8,y:19));p.closeSubpath() }
        fill(&q,p,color);stroke(&q,line([(29,14),(102,14)]),Ink.gold.opacity(0.24),1)
    }
    private func circle(_ c: inout GraphicsContext,x:CGFloat,y:CGFloat,r:CGFloat,fill color:Color,outline:Color?=nil) { let p=Path(ellipseIn:CGRect(x:x-r,y:y-r,width:r*2,height:r*2));fill(&c,p,color);if let outline {stroke(&c,p,outline,1.8)} }
    private func polygon(_ points:[(CGFloat,CGFloat)]) -> Path { Path { p in guard let f=points.first else{return};p.move(to:CGPoint(x:f.0,y:f.1));for v in points.dropFirst(){p.addLine(to:CGPoint(x:v.0,y:v.1))};p.closeSubpath() } }
    private func line(_ points:[(CGFloat,CGFloat)]) -> Path { Path { p in guard let f=points.first else{return};p.move(to:CGPoint(x:f.0,y:f.1));for v in points.dropFirst(){p.addLine(to:CGPoint(x:v.0,y:v.1))} } }
    private func fill(_ c: inout GraphicsContext,_ p:Path,_ color:Color) { c.fill(p,with:.color(color)) }
    private func stroke(_ c: inout GraphicsContext,_ p:Path,_ color:Color,_ width:CGFloat) { c.stroke(p,with:.color(color),style:StrokeStyle(lineWidth:width,lineCap:.round,lineJoin:.round)) }
    private func fillStroke(_ c: inout GraphicsContext,_ p:Path,_ color:Color,_ border:Color,_ width:CGFloat) { fill(&c,p,color);stroke(&c,p,border,width) }
}
