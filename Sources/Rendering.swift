import SceneKit
import simd

extension World {
    func lighting() {
        func light(_ kind:SCNLight.LightType,_ hex:Int,_ strength:Double,_ p:V)->SCNNode {
            let node=SCNNode(),l=SCNLight()
            l.type=kind;l.color=color(hex);l.intensity=strength
            node.light=l;node.place(p);scene.rootNode.addChildNode(node)
            return node
        }
        let sun=light(.directional,0xffefd4,1020,sunlight*200)
        sun.look(at:SCNVector3Zero)
        sunNode=sun
        let l=sun.light!
        l.castsShadow=true;l.shadowMode = .forward;l.shadowCascadeCount=3
        l.shadowMapSize=CGSize(width:2048,height:2048);l.shadowSampleCount=8
        l.maximumShadowDistance=220;l.shadowRadius=3;l.shadowColor=color(0x102e45,0.87)
        l.shadowBias=1.2;l.zFar=1500
        _=light(.ambient,0xc3dcff,540,.zero)
        for x in [-15.0,-6.7] {
            let lamp=light(.omni,0xfff1d9,680,V(x,5.3,327))
            lamp.light?.attenuationStartDistance=2;lamp.light?.attenuationEndDistance=10.6
        }
        taskLight=light(.omni,0xe5f9ff,620,.zero)
        taskLight.light?.attenuationStartDistance=1.6;taskLight.light?.attenuationEndDistance=7.1
        camera.camera?.screenSpaceAmbientOcclusionIntensity=0.82
        camera.camera?.screenSpaceAmbientOcclusionRadius=0.38
        camera.camera?.vignettingIntensity=0.23;camera.camera?.vignettingPower=1.6
    }
    func setupService() {
        player=Technician(self,0xf68126,true)
        actors=crew.map {Technician(self,$0.coat,false)}
        setupInstruments()
        bucket=add(kitBucket())
        attachments=(0..<4).map {add(workTool($0))}
        let wheel=Mesh()
        for i in 0..<4 {
            let a=Double(i)*pi/2
            wheel.tube(V(0.13*cos(a),0.13*sin(a),0),V(0.2*cos(a),0.2*sin(a),0),0.014,0.014,yellow,5)
        }
        disc=add(wheel)
        let spark=Mesh()
        for i in 0...13 {
            let a=Double(i)*0.45
            spark.finish = .glow
            spark.tube(V(0.21*cos(a),0.21*sin(a),0),V(0.36*cos(a),0.36*sin(a),0.04),0.008,0.001,yellow,4)
        }
        sparks=add(spark)
        for i in 0..<(2*spans) {
            let line=Mesh()
            line.finish = .canvas
            line.tube(.zero,V(0,1,0),0.019,0.019,i<spans ? yellow:red,8)
            lines.append(add(line))
        }
        let roll=Mesh()
        for k in 0..<8 {roll.tube(V(-0.2,0.093*cos(Double(k)*pi/4),0.093*sin(Double(k)*pi/4)),V(0.2,0.093*cos(Double(k)*pi/4),0.093*sin(Double(k)*pi/4)),0.008,0.008,0xacc5cd,5)}
        roller=add(roll)
        stationKit=add(roofRig())
        let trolley=Mesh()
        for side in [-1.0,1.0] {
            trolley.box(V(side*0.66,0.45,0),V(0.23,0.21,0.32),navy)
            trolley.tube(V(side*0.66,0.45,0),V(side*0.29,-0.66,0.02),0.023,0.023,side>0 ? red:yellow,7)
        }
        runner=add(trolley)
        for state in 0...4 {
            let chip=Mesh()
            let colors=[0x462e23,0x57606b,0x9ca9aa,0xe9b37c,0xf3f4ea]
            chip.oval(.zero,V(0.086,0.086,0.016),colors[state],8,3)
            if state<4 {chip.pole(.zero,0,0.021,0.017,0.017,yellow,6)}
            let proto=add(chip)
            chips.append([proto])
            for _ in 1..<spots.count {
                if preview {chips[state].append(add(chip))}
                else {let n=proto.clone();scene.rootNode.addChildNode(n);chips[state].append(n)}
            }
        }
    }
    func worksite(_ g:Game) {
        let s=g.s,f=g.farm
        let live = !g.titleScreen
        let work=live && s.mode == .repair
        let hanging=live && (s.mode == .rope || work || g.inspecting || s.mode == .passage)
        let exposed=live && s.active && g.rigged
        stationKit.isHidden = !exposed
        stationKit.place(xyz(f.p,f.h+2.64))
        let base=f.p+P(g.offset,g.transferZ)
        runner.isHidden = !live || s.mode != .passage
        runner.place(xyz(f.p+P(0,max(4.64,g.transferZ-0.42)),g.ropeTop))
        fullLines(g,exposed,hanging)
        instrumentView(g)
        updatePaint(g)
        bucket.isHidden = !hanging
        bucket.place(xyz(base+P(-0.64,-0.96),g.ropeEye-0.42+0.034*sin(s.elapsed*2)))
        bucket.rotate(0,0,sin(s.elapsed*1.6)*0.063)
        for (i,p) in spots.enumerated() {
            let state=min(4,s.phase+(s.done.contains(i) ? 1:0))
            for j in chips.indices {
                let n=chips[j][i];n.isHidden = !exposed || s.fixed || state != j
                if !n.isHidden {
                    n.place(xyz(f.p+P((p.x-0.5)*2,bladePlane-0.056+Double(i)*0.0004),g.damage+(0.5-p.y)*1.3))
                }
            }
        }
        for (i,tool) in attachments.enumerated() {tool.isHidden = !work || i != g.toolIndex}
        disc.isHidden = !work || g.toolIndex != 1
        roller.isHidden = !work || g.toolIndex != 3
        sparks.isHidden=disc.isHidden || !g.pressed || !g.onBlade(g.aimPoint)
        if work {
            let aim=g.repairAim,active=g.pressed && g.onBlade(g.aimPoint)
            let v=xyz(f.p+P((aim.x-0.5)*2,bladePlane+(active ? 0.02:0.14)),g.damage+(0.5-aim.y)*1.3)
            let tool=attachments[g.toolIndex]
            tool.place(v)
            let spin=active ? s.elapsed:0
            tool.rotate(0,0,[0.26,0.027,0.1,0.08][g.toolIndex]*sin(spin*(g.toolIndex==1 ? 108:25)))
            disc.place(v+V(0,0,0.086));disc.rotate(0,0,spin*33)
            sparks.place(v+V(0,0,0.11));sparks.rotate(0,0,spin*17)
            roller.place(v+V(0,0,0.08));roller.rotate(aim.y*19+spin*9,0)
        }
    }
    func bodyAndCamera(_ g:Game) {
        let s=g.s,f=g.farm
        let intro=g.titleScreen
        let ride=s.mode == .lift || s.mode == .down
        let indoors=ride || s.mode == .hatch || s.mode == .lobby || s.mode == .top
        taskLight.isHidden = !indoors || intro
        let platformY=min(s.height,f.h)+1.74*(1-min(s.height,f.h)/f.h)
        platform.isHidden=intro || !(ride || s.mode == .lobby || s.mode == .top)
        platform.place(xyz(f.p,platformY))
        railings.isHidden = !ride || s.ladder || intro
        railings.place(xyz(f.p,platformY))
        for (i,npc) in actors.enumerated() {
            let (p,a,k)=crew[i].pose(s.elapsed)
            npc.root.isHidden=intro || distance(p,s.mode == .drive ? s.van:s.pos)>125
            if !npc.root.isHidden {npc.pose(xyz(p,0.053),a,k)}
        }
        let other=g.third && !g.inspecting && s.mode != .hatch && s.mode != .repair && s.mode != .drive && !intro
        player.root.isHidden = !other
        parcel.isHidden=intro || !s.hand
        if s.hand && parcel.parent !== (other ? player.root:camera) {
            if other {player.root.addChildNode(parcel);parcel.place(V(0,0.127,-0.48))}
            else {camera.addChildNode(parcel);parcel.place(V(0.32,-0.39,-0.69))}
        }
        let stroll=sin(g.bob)*g.strideAmount
        let crossing=s.mode == .passage
        let suspended=s.mode == .rope || s.mode == .repair || g.inspecting
        let t=crossing ? ease(g.passage,0,1):(suspended ? 1.0:0)
        let yawBody=ride ? (s.ladder ? pi:0):(suspended ? 0:(crossing && s.returning != true ? pi*(1-ease(g.passage,0.18,0.85)):s.yaw))
        var stride=stroll
        yaw=s.yaw;pitch=s.pitch
        if intro {
            let a=0.15*sin(g.clock*0.095)
            eye=xyz(farms[0].p+P(85*sin(a),85*cos(a)),86)
            yaw = -0.37-a;pitch=0.05
        } else {
            switch s.mode {
            case .foot:eye=xyz(s.pos,1.72+stroll*0.037)
            case .drive:
                if g.cabin {eye=xyz(s.van+dir(s.heading)*1.55-right(s.heading)*0.51,1.97)}
                else {
                    eye=xyz(s.van-dir(s.yaw)*9.4,4.76);pitch-=0.245
                    if farms.contains(where:{distance($0.p,P(eye.x,eye.z))<4.2}) {eye=xyz(s.van,3.75)}
                }
            case .lift,.down:
                stride=s.ladder ? sin(s.height*3.93):0
                eye=xyz(f.p+P(0,0.06+(s.ladder ? 0.57:0)),platformY+stride*0.031)
            case .lobby,.top:
                eye=xyz(f.p+g.inside,platformY+stroll*0.028)
            case .roof:eye=xyz(f.p+g.inside,g.ropeTop+stroll*0.027)
            case .hatch:eye=xyz(f.p+P(0,2.44+1.05*ease(s.height-f.h,3.54,roofRise)),s.height)
            case .passage,.rope,.repair,.inspect:
                stride=sin(s.height*2.35)*0.32*ease(s.height,0,2)
                eye=xyz(f.p+P(g.offset,g.transferZ),g.ropeEye+sin(t*pi)*0.13)
            }
        }
        if indoors {taskLight.place(eye+V(0,0.68,-0.15))}
        if other {
            player.pose(eye-V(0,1.65,0),yawBody,stride,t*ease(s.height,0,2),s.hand,ride && s.ladder)
            let radius=indoors ? (ride ? (s.ladder ? 1.49:1.04):2.08):(crossing ? 1.58+t*1.84:3.47)
            pitch=clamp(s.pitch,-0.97,0.68)-0.115
            let anchor=eye-V(0,0.22,0)
            let shift=xyz(-dir(yaw)*cos(pitch)*radius+right(yaw)*(indoors ? 0.42:0.6),-sin(pitch)*radius+0.23)
            eye=anchor
            for i in 1...24 {
                let p=anchor+shift*(Double(i)/24)
                let q=P(p.x,p.z)
                if s.mode == .foot && (!g.allowed(q,false) || p.y<0.24) {break}
                if (ride || s.mode == .lobby) && (distance(q,f.p)>1.77 || p.y<0.33) {break}
                if s.mode == .top {
                    let rel=q-f.p
                    if p.y>f.h+1.24 || (p.y<f.h-1.42 && rel.y<10.5) || rel.y < -6.86 {break}
                    if abs(rel.x)>(rel.y>1.0 && rel.y<10 ? 1.21:2.25) {break}
                    if !g.rigged && rel.y>4.99 {break}
                }
                if (crossing || s.mode == .roof) && p.y<f.h+2.94 {break}
                if suspended && (p.z<f.p.y+8.28 || p.y<0.24 || (p.z<f.p.y+11.07 && abs(p.y-f.h)<2.57)) {break}
                eye=p
            }
            if distance(eye,anchor)<0.65 {player.root.isHidden=true;eye=anchor+V(0,0.22,0)}
        }
        camera.place(eye);camera.rotate(pitch,yaw)
    }
}
