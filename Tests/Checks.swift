import AppKit
import SceneKit
import simd
func tests() throws {
    let file=URL(fileURLWithPath:".build/test-save.json")
    try? FileManager.default.removeItem(at:file)
    let g=Game(file)
    func hold(_ key:UInt16,_ duration:Double) {
        g.keys=[key];for _ in 0..<Int(duration*60) {g.step(1/60)};g.keys=[]
    }
    func walk(_ end:P) {
        for _ in 0..<800 {
            if distance(g.s.pos,end)<0.1 {return}
            g.s.yaw=angle(end-g.s.pos);hold(13,0.017)
        }
        fatalError("walk \(end) at \(g.s.pos)")
    }
    func drive(_ end:P) {
        g.keys=[13]
        for _ in 0..<2400 {
            if distance(g.s.van,end)<15 {break}
            g.s.heading=angle(end-g.s.van);g.s.yaw=g.s.heading;g.step(1/60)
        }
        hold(49,1.3)
        precondition(distance(g.s.van,end)<16,"drive \(end) at \(g.s.van)")
    }
    g.key(5);precondition(g.panel == .graphics)
    g.graphics=Graphics();g.adjustGraphics(0,1)
    precondition(g.graphics.profile==3 && Game(file).graphics==g.graphics)
    g.adjustGraphics(0,-1);g.key(53);precondition(g.panel == .intro)
    g.key(36)
    for i in farms.indices {
        walk(P(-12,326));g.key(14);precondition(g.panel == .contract)
        g.key(36);precondition(g.s.active)
        for j in 0..<4 {
            walk(P(-6.5,326));g.key(3);precondition(g.s.hand)
            walk(P(-2.2,324.5));walk(P(0,322.8))
            g.key(5);precondition(!g.s.hand && g.s.load==j+1)
            if j<3 {walk(P(-2.2,325.7))}
        }
        g.key(14);precondition(g.s.mode == .drive)
        if i>0 {drive(P(0,roads[i-1]))}
        let arrival = i==0 ? P(0,-174):P(g.farm.p.x,roads[i-1])
        drive(arrival)
        precondition(g.parked)
        g.key(14);g.key(3);precondition(g.s.kit,"pickup at \(g.s.pos)")
        if i==0 {walk(P(-2.5,g.s.pos.y));walk(P(-2.5,-170));walk(P(4,-170))}
        walk(g.farm.door+P(0,1.1))
        func inside(_ end:P) {
            for _ in 0..<650 {
                if distance(g.inside,end)<0.072 {return}
                g.s.yaw=angle(end-g.inside);hold(13,0.017)
            }
            fatalError("interior \(end) at \(g.inside)")
        }
        g.key(14);precondition(g.s.mode == .lobby)
        inside(P(-0.9,0.1))
        g.key(14);precondition(g.s.outside)
        g.key(14);precondition(g.s.mode == .lobby)
        hold(0,0.01);g.keys=[]
        for _ in 0..<160 {g.step(1/60)}
        g.key(i==1 ? 37:14);precondition(g.s.mode == .lift)
        hold(13,1);let paused=g.s.height
        g.step(0.04);precondition(g.s.height==paused)
        hold(1,0.33);precondition(g.s.height<paused)
        if i==0 {g.liftButton=1;for _ in 0..<830 {g.step(1/60)};g.liftButton=0} else {hold(13,40)}
        g.key(14);precondition(g.s.mode == .top)
        g.key(48);precondition(g.panel == .inventory);g.key(48)
        g.key(9);precondition(g.third);g.key(9)
        inside(hatchPoint);g.key(14);precondition(g.s.mode == .hatch)
        hold(13,0.8);let mid=g.s.height;g.step(0.05);precondition(g.s.height==mid)
        hold(13,2);precondition(g.s.mode == .roof && g.s.height==g.ropeTop)
        inside(edgePoint);g.key(14);precondition(!g.rigged && g.s.mode == .roof)
        inside(P(-0.88,4.06));g.key(14);precondition(g.rigged)
        inside(edgePoint);g.key(14);precondition(g.s.mode == .passage)
        hold(6,0.5);let t=g.passage;g.step(0.05);precondition(t==g.passage)
        hold(6,1.34);precondition(g.s.mode == .rope)
        if i==0 {
            hold(6,51);precondition(g.grounded)
            g.key(14);precondition(g.s.mode == .foot && g.nearLine)
            g.key(14);precondition(g.s.mode == .rope)
            hold(12,(g.damage+0.29)/2.7)
        } else {hold(6,(g.farm.loss+roofRise+0.29)/2.7)}
        precondition(g.nearPatch,"miss at \(g.s.height), lateral \(g.offset)")
        g.key(15);g.key(14);precondition(g.inspecting && g.instrument==4)
        g.s.yaw=0.59;g.useInstrument();precondition(!g.s.photo)
        hold(0,0.68)
        func aim(_ p:P) {
            let d=ropeZ-bladePlane
            g.s.yaw=atan(((p.x-0.5)*2-g.offset)/d)
            g.s.pitch=atan(((0.5-p.y)*1.3+g.damage-g.s.height)*cos(g.s.yaw)/d)
        }
        aim(P(0.5,0.5));g.useInstrument();precondition(g.s.photo)
        g.key(22);g.s.yaw=0.55;g.useInstrument();precondition(g.s.measured==nil)
        aim(spots[0]);g.useInstrument();precondition(abs(g.s.measured!-g.damage)<0.001)
        g.key(14);precondition(g.s.mode == .repair)
        let aside=P(0.95,-0.19)
        func press(_ j:Int,_ pos:P) {
            g.key(toolKeys[j]);g.pressed=true;g.cursor=pos;g.brush(pos);g.pressed=false
        }
        press(1,P(7,7));precondition(g.traceCount==0)
        press(3,aside);precondition(g.traceCount>0 && g.grade<100)
        g.save();precondition(Game(file).traceCount==g.traceCount)
        press(0,aside);precondition(g.traceCount==0)
        press(1,aside);precondition(g.traceCount>0)
        press(2,aside);press(3,aside);precondition(g.traceCount==0)
        if i==2 {press(3,aside)}
        for j in 0..<4 {
            g.key(toolKeys[j]);g.pressed=true;g.cursor=spots[0]
            for p in spots {
                let d=11.38-bladePlane
                g.s.yaw=atan(((p.x-0.5)*2-g.offset)/d)
                g.s.pitch=atan(((0.5-p.y)*1.3+g.damage-g.s.height)*cos(g.s.yaw)/d)
                g.step(1/60)
            }
            precondition(g.s.phase==j+1)
            let resumed=Game(file)
            precondition(resumed.s.phase==g.s.phase && resumed.s.job==i)
        }
        if i==2 {
            precondition(g.s.mode == .repair && g.traceCount>0)
            g.key(14)
        }
        precondition(g.s.fixed)
        if i==1 {
            hold(12,16);precondition(g.s.mode == .roof)
            inside(P(0,3.54));g.key(14);precondition(g.s.mode == .hatch)
            hold(1,3);precondition(g.s.mode == .top)
            inside(.zero);g.key(14);hold(1,15);g.key(14)
            precondition(g.s.mode == .lobby)
            inside(P(-1,0.3));inside(P(-1,2.1));g.key(14)
        } else {
            hold(6,52);precondition(g.grounded)
            g.key(14)
        }
        precondition(g.s.mode == .foot)
        if i>0 {walk(P(g.rear.x-dir(g.s.heading).x,g.s.van.y-4))}
        walk(g.rear-dir(g.s.heading))
        g.key(14);precondition(g.panel == .report)
        g.key(36);precondition(g.panel == .paid)
        print("PASS",farms[i].code,g.s.cash)
        g.key(36)
    }
    precondition(g.complete && g.s.cash==14500)
    g.key(53);g.key(45);g.key(36);precondition(g.s.cash==0 && !g.complete)
    let world=World()
    world.update(g)
    precondition(world.scene.rootNode.childNodes.count>=9)
    for mode in [Mode.lobby,.lift,.top,.hatch,.roof,.passage,.rope,.inspect,.repair] {
        g.s.mode=mode;g.s.active=true;g.s.thirdPerson=true;g.s.station=true;g.s.height=g.farm.h
        world.update(g)
        precondition(world.eye.x.isFinite && world.eye.y.isFinite && world.eye.z.isFinite)
    }
    precondition(world.scene.rootNode.childNodes.contains{$0.light?.castsShadow==true})
    precondition(surfaces[Finish.asphalt.rawValue].material.normal.contents != nil)
    precondition(world.lines.count==spans*2 && abs(world.lines.last!.simdPosition.y)<10)
    g.graphics=Graphics.profiles[0];world.update(g)
    precondition(!world.sunNode.light!.castsShadow && world.grassNode.isHidden && world.camera.camera!.zFar==600)
    print("PASS SceneKit, full ropes, roof, documentation, damage, graphics, save and reset")
    if CommandLine.arguments.contains("--preview"){try previews()}
}
