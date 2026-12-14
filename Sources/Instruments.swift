import SceneKit
import simd

extension World {
    func setupInstruments() {
        let photo=Mesh()
        photo.finish = .rubber
        photo.box(.zero,V(0.39,0.245,0.132),0x212e3a)
        photo.box(V(0.171,0,0.03),V(0.086,0.249,0.15),0x354854)
        photo.box(V(-0.02,0.139,0),V(0.139,0.082,0.103),navy)
        photo.box(V(0.135,0.135,0),V(0.052,0.035,0.06),red)
        photo.tube(V(0,0,-0.05),V(0,0,-0.26),0.108,0.086,ink,18)
        photo.finish = .glow
        photo.box(V(-0.038,0,0.069),V(0.249,0.165,0.009),0x164653)
        photo.letters("WW",V(-0.038,0,0.076),0.017,mint)
        for i in 0...2 {photo.box(V(0.152,Double(i)*0.057-0.059,0.11),V(0.036,0.024,0.013),i==0 ? yellow:mist)}
        let meter=Mesh()
        meter.finish = .rubber
        meter.box(.zero,V(0.142,0.298,0.103),yellow)
        meter.box(V(0,0,0.05),V(0.121,0.273,0.017),ink)
        meter.finish = .glow
        meter.box(V(0,0.069,0.064),V(0.095,0.085,0.008),0x204c47)
        meter.letters("M",V(0,0.069,0.072),0.011,mint)
        meter.tube(V(0,-0.033,0.051),V(0,-0.033,0.074),0.031,0.03,red,16)
        meter.box(V(0,-0.095,0.069),V(0.062,0.015,0.016),mist)
        for mesh in [photo,meter] {
            mesh.finish = .canvas
            let x:Double=mesh===photo ? 0.225:0.083
            mesh.oval(V(x,-0.041,0.028),V(0.053,0.098,0.078),0x1e3443)
            mesh.tube(V(x,-0.091,0.047),V(x+0.107,-0.32,0.24),0.05,0.079,0xe68c23)
            let n=add(mesh);camera.addChildNode(n);instruments.append(n)
        }
        let beam=Mesh(),point=Mesh()
        beam.finish = .glow;point.finish = .glow
        beam.tube(.zero,V(0,1,0),0.0026,0.0026,0xff483a,5)
        point.oval(.zero,V(repeating:0.026),0xff2511,8)
        laser=add(beam);laserPoint=add(point)
    }
    func instrumentView(_ g:Game) {
        let active=g.inspecting && !g.titleScreen
        let photo=g.instrument==4
        instruments[0].isHidden = !active || !photo
        instruments[1].isHidden = !active || photo
        let rise=ease(g.s.elapsed-g.raisedAt,0,0.29)
        let kick=sin(pi*clamp(g.cameraTime/0.28,0,1))
        instruments[0].place(V(0.05,-0.65+rise*0.305+kick*0.028,-0.82))
        instruments[0].rotate(-0.11+kick*0.076,-0.06,-0.04)
        instruments[1].place(V(0.23,-0.46+rise*0.302,-0.56))
        instruments[1].rotate(-0.21,-0.19,-0.11)
        laser.isHidden = !active || photo || !g.onBlade(g.aimPoint)
        laserPoint.isHidden=laser.isHidden
        if !laser.isHidden {
            let from=eye+xyz(right(yaw)*0.22+dir(yaw)*0.61,-0.019+sin(pitch)*0.61)
            let to=xyz(g.farm.p+P(g.aimPoint.x,bladePlane),g.aimHeight)
            laser.place(from);laserPoint.place(to)
            laser.simdScale=SIMD3(1,Float(distance(from,to)),1)
            laser.simdOrientation=simd_quatf(from:SIMD3(0,1,0),to:SIMD3<Float>(normalize(to-from)))
        }
    }
    func updatePaint(_ g:Game) {
        guard lastTraceRevision != g.traceRevision else {return}
        lastTraceRevision=g.traceRevision
        for n in paintNodes.values {n.removeFromParentNode()}
        if preview {meshes.removeAll{pair in paintNodes.values.contains(where:{$0===pair.0})}}
        paintNodes.removeAll()
        guard let all=g.s.traces else {return}
        for (i,cells) in all where !cells.isEmpty && rotors.indices.contains(i) {
            let m=Mesh()
            for (id,kind) in cells {
                let p=cellPoint(id),v=V(p.x,-p.y,0.438+Double(id%5)*0.00015)
                let dx=V(cell*0.5,0,0),dy=V(0,cell*0.5,0)
                let radius=1.36+0.12*sin(Double(id)*8.31)
                var last=v+dx*radius
                for j in 1...8 {
                    let a=Double(j)*pi/4
                    let next=v+dx*(radius*cos(a))+dy*(radius*sin(a))
                    m.tri(v,last,next,kind.tint,0.96+Double(id%4)*0.018)
                    last=next
                }
                if kind == .scratch {
                    let t=Double(id%11)*0.06
                    let start=v-dx*0.79-dy*t+V(0,0,0.003)
                    m.tri(start,start+dy*0.23,v+dx+dy*(0.78-t)+V(0,0,0.003),ink)
                }
            }
            let n=add(m);rotors[i].addChildNode(n);paintNodes[i]=n
        }
    }
}
extension HUD {
    func inspectionHUD() {
        let g=game,photo=g.instrument==4,valid=g.onBlade(g.aimPoint)
        let green=photo ? (abs(g.aimHeight-g.damage)<0.55 && abs(g.aimPoint.x)<0.73):g.aimed
        paint(22,21,316,92,ink,15,0.94)
        label("DOKUMENTACJA   /   "+g.farm.code,41,37,13,mint,.bold,0,true)
        label(photo ? "Aparat":"Dalmierz laserowy",40,62,20,white,.bold)
        paint(w-264,21,243,92,ink,14,0.93)
        label(g.s.photo ? "✓   Zdjęcie usterki":"○   Zdjęcie usterki",w-244,39,15,g.s.photo ? mint:mist,.semibold)
        label("Wysokość   "+g.measuredText,w-244,71,16,g.s.measured==nil ? mist:mint,.bold)
        if photo {
            let k=min(0.34*h,0.25*w)*(1-0.11*sin(pi*clamp(g.cameraTime/0.24,0,1)))
            for a in [-1.0,1.0] {for b in [-1.0,1.0] {
                let corner=P(x+k*a,y+k*0.64*b)
                let tint=green ? mint:white
                segment(corner,corner-P(25*a,0),tint,3);segment(corner,corner-P(0,25*b),tint,3)
            }}
            dotAt(P(x,y),2.5,green ? mint:white)
        } else {
            let reading=valid ? String(format:"%.2f m",g.aimHeight):"Poza łopatą"
            paint(x-83,y-68,166,35,ink,9,0.94)
            label(reading,x,y-60,15,green ? mint:yellow,.bold,0.5,true)
            dotAt(P(x,y),7,red,0.3);dotAt(P(x,y),3,0xff2914)
        }
        paint(x-334,h-68,668,45,ink,12,0.96)
        let action=photo ? "LPM   Zrób zdjęcie":"LPM   Zapisz pomiar"
        let next=g.documented ? "E   Naprawa":(photo ? "6   Dalmierz":"5   Aparat")
        label(action+"      "+next+"      Esc   Liny",x,h-55,15,white,.bold,0.5)
        if g.timeout>0 {
            paint(x-184,126,368,38,ink,10,0.92)
            label(g.message,x,136,14,mint,.bold,0.5)
        }
        if g.cameraTime<0.24 {
            let k=sin(pi*g.cameraTime/0.24)
            paint(0,0,w,h*0.47*k,ink);paint(0,h-h*0.47*k,w,h*0.47*k,ink)
        } else if g.cameraTime<0.43 {paint(0,0,w,h,white,0,0.52*(0.43-g.cameraTime)/0.19)}
    }
}
