import AppKit
import simd
import SceneKit
func bitmap(_ w:Int,_ h:Int,_ file:String,_ draw:(NSBitmapImageRep)->Void) throws {
    let img=NSBitmapImageRep(bitmapDataPlanes:nil,pixelsWide:w,pixelsHigh:h,bitsPerSample:8,samplesPerPixel:4,hasAlpha:true,isPlanar:false,colorSpaceName:.deviceRGB,bytesPerRow:w*4,bitsPerPixel:32)!
    NSGraphicsContext.saveGraphicsState()
    let ctx=NSGraphicsContext(bitmapImageRep:img)!
    NSGraphicsContext.current=NSGraphicsContext(cgContext:ctx.cgContext,flipped:true)
    ctx.cgContext.translateBy(x:0,y:CGFloat(h));ctx.cgContext.scaleBy(x:1,y:-1)
    draw(img)
    NSGraphicsContext.restoreGraphicsState()
    try img.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:file))
}
func previews() throws {
    let game=Game(),world=World(preview:true)
    let w=960,h=600
    let hud=HUD(game,world);hud.frame=NSRect(x:0,y:0,width:w,height:h)
    func render(_ name:String) throws {
        world.update(game)
        try bitmap(w,h,".build/"+name+".png") {img in
            let bytes=img.bitmapData!
            var buffer=[Double](repeating:0,count:w*h)
            for y in 0..<h {for x in 0..<w {
                let i=(y*w+x)*4
                bytes[i]=UInt8(65+y*152/h);bytes[i+1]=UInt8(155+y*90/h);bytes[i+2]=240;bytes[i+3]=255
            }}
            let visible = world.meshes.filter { node,_ in
                var current:SCNNode?=node
                while let n=current {
                    if n.isHidden {return false}
                    if n === world.scene.rootNode {return true}
                    current=n.parent
                }
                return false
            }
            let front=xyz(dir(world.yaw)*cos(world.pitch),sin(world.pitch))
            let side=xyz(right(world.yaw),0),up=cross(side,front)
            let fov=tan(32*pi/180)*2/Double(h)
            for (node,m) in visible {
                let matrix=node.simdWorldTransform
                func project(_ v:Vertex)->V {
                    let p=matrix*SIMD4(v.point,1)
                    let pt=V(Double(p.x),Double(p.y),Double(p.z))
                    let d=pt-world.eye
                    let z=dot(P(d.x,d.z),dir(world.yaw))*cos(world.pitch)+d.y*sin(world.pitch)
                    let scale=Double(h)*0.5/tan(32*pi/180)
                    return V(dot(P(d.x,d.z),right(world.yaw))*scale,
                             (dot(P(d.x,d.z),dir(world.yaw))*sin(world.pitch)-d.y*cos(world.pitch))*scale,z)
                }
                func screen(_ v:V)->V {V(Double(w)/2+v.x/v.z,Double(h)/2+v.y/v.z,v.z)}
                func triangle(_ a:V,_ b:V,_ c:V,_ vertex:Vertex) {
                    let lo=simd_min(a,simd_min(b,c)),hi=simd_max(a,simd_max(b,c))
                    if hi.x<0 || lo.x>=Double(w) || hi.y<0 || lo.y>=Double(h) {return}
                    let u=b-a,v=c-a,det=u.x*v.y-v.x*u.y
                    if abs(det)<0.01 {return}
                    let finish=Finish(rawValue:vertex.kind)!,surface=surfaces[vertex.kind]
                    func transform(_ v:SIMD3<Float>,_ w:Float)->V {
                        let p=matrix*SIMD4(v,w)
                        return V(Double(p.x),Double(p.y),Double(p.z))
                    }
                    let n=normalize(transform(vertex.normal,0))
                    let axis=transform(SIMD3(vertex.tangent.x,vertex.tangent.y,vertex.tangent.z),0)
                    let bitangent=cross(n,axis)
                    let v0=world.eye-transform(vertex.point,1)
                    let indoors=game.s.mode == .top || game.s.mode == .lift || game.s.mode == .lobby || game.s.mode == .foot && game.s.pos.x < -3
                    let light=indoors ? normalize(v0+V(0,1.3,0)):sunlight
                    let k=finish.unlit ? 1:sqrt(0.39+0.72*abs(dot(n,light)))
                    let col=SIMD4<Float>(sqrt(vertex.tint.x),sqrt(vertex.tint.y),sqrt(vertex.tint.z),1)*Float(k)
                    for y in max(0,Int(lo.y))...min(h-1,Int(hi.y)) {
                        for x in max(0,Int(lo.x))...min(w-1,Int(hi.x)) {
                            let q=Double(x)-a.x,r=Double(y)-a.y
                            let l=(q*v.y-r*v.x)/det,k=(r*u.x-q*u.y)/det
                            if l<0 || k<0 || l+k>1 {continue}
                            let inv=(1-l-k)/a.z+l/b.z+k/c.z,j=y*w+x
                            if inv<=buffer[j] {continue}
                            buffer[j]=inv
                            let t=Float(clamp((1/inv-180)/1540,0,1))
                            var rgb=col*255
                            if !surface.pixels.isEmpty && inv>0.006 {
                                let d=front+side*(Double(x-w/2)*fov)-up*(Double(y-h/2)*fov)
                                let hit=v0+d/inv
                                let a=Int((Double(vertex.uv.x)+dot(hit,axis)/finish.repeatSize)*256)&255
                                let b=Int((Double(vertex.uv.y)+dot(hit,bitangent)/finish.repeatSize)*256)&255
                                let idx=(b*256+a)*4
                                let mix=Float(min(1,inv*45))
                                for c in 0...2 {rgb[c]*=1-mix+mix*Float(surface.pixels[idx+c])/255}
                            }
                            rgb=rgb*(1-t)+SIMD4<Float>(201,237,242,255)*t
                            for b in 0..<3 {bytes[j*4+b]=UInt8(clamping:Int(rgb[b]))}
                        }
                    }
                }
                for i in stride(from:0,to:m.vertices.count,by:3) {
                    let a=project(m.vertices[i]),b=project(m.vertices[i+1]),c=project(m.vertices[i+2]),col=m.vertices[i]
                    let near=0.06
                    if min(a.z,b.z,c.z)>=near {triangle(screen(a),screen(b),screen(c),col);continue}
                    if max(a.z,b.z,c.z)<near {continue}
                    var prev=c,poly=[V]()
                    for p in [a,b,c] {
                        if (prev.z<near) != (p.z<near) {poly.append(screen(prev+(p-prev)*((near-prev.z)/(p.z-prev.z))))}
                        if p.z>=near {poly.append(screen(p))}
                        prev=p
                    }
                    for j in 2..<poly.count {triangle(poly[0],poly[j-1],poly[j],col)}
                }
            }
            hud.draw(hud.bounds)
        }
    }
    try render("intro");game.key(5);try render("graphics");game.key(53);game.key(36);try render("office")
    game.key(9);try render("third");game.key(9)
    game.s.mode = .drive;game.s.active=true;game.s.load=4;game.s.pitch=0;game.s.van=P(0,-95);try render("drive")
    game.s.kit=true;game.s.pos=game.farm.door
    game.enterTower();try render("lobby")
    game.s.mode = .lift;game.s.height=63;game.s.yaw=0;game.s.outside=true;try render("lift")
    game.s.mode = .top;game.s.room = .zero;game.s.height=108;game.s.yaw=0;game.s.pitch = -0.13;try render("height")
    game.s.yaw=pi;game.s.pitch = 0.26;game.s.room=P(0,0.12);try render("hatch")
    game.s.mode = .roof;game.s.height=game.ropeTop;game.s.room=P(0,0.3);game.s.pitch = -0.34
    try render("roof");game.s.station=true;try render("rig")
    game.s.yaw=0;game.s.pitch=0
    game.s.mode = .rope;game.s.height=96;try render("rope")
    game.key(9);try render("suspended");game.key(9)
    game.s.stable=true;game.beginInspection(4);game.s.elapsed+=0.7;try render("camera")
    game.useInstrument();game.key(22);game.s.elapsed+=0.8;game.s.yaw=atan(-0.74/(ropeZ-bladePlane));try render("laser")
    game.useInstrument();game.beginRepair();game.s.tool=1;game.s.phase=1;game.pressed=true;try render("repair")
    game.s.tool=3;game.cursor=P(-0.23,0.17);game.brush(P(-0.18,0.88));game.s.tool=1;game.cursor=P(1.11,0.03);game.brush(P(1.11,0.55));try render("mistakes")
    game.key(48);try render("inventory");game.key(48)
    game.s.mode = .rope;game.s.stable=false;game.s.fixed=true;game.s.height=0;game.s.pitch=1.28;try render("ground")
    try bitmap(1024,1024,".build/Icon.png"){_ in
        paint(64,64,896,896,ink,205)
        NSBezierPath(roundedRect:NSRect(x:64,y:64,width:896,height:896),xRadius:205,yRadius:205).addClip()
        NSGradient(starting:color(0x0f4968),ending:color(0x048e99))!.draw(in:NSRect(x:64,y:64,width:896,height:896),angle:90)
        dotAt(P(728,325),110,yellow)
        dotAt(P(239,1491),801,0x68d49e)
        dotAt(P(790,1565),850,0x0b5b69)
        segment(P(464,427),P(464,835),snow,37)
        logo(P(464,427),306,white)
        dotAt(P(464,427),32,teal)
    }
}
