import AppKit
import SceneKit
import AVFoundation

final class Audio {
    var players=[String:AVAudioPlayer]()
    init() {
        var random=RNG()
        for (name,freq,seconds) in [("pay",740.0,0.42),("ok",523.0,0.14),("photo",190.0,0.08),("engine",62.0,2.0),("wind",0.0,3.0),("grind",320.0,1.0),("hoist",93.0,1.0),("brush",3.0,1.0)] {
            let count=Int(22050*seconds)
            var wav=Data()
            func tag(_ v:String){wav.append(contentsOf:v.utf8)}
            func u16(_ n:Int){withUnsafeBytes(of:UInt16(truncatingIfNeeded:n).littleEndian){wav.append(contentsOf:$0)}}
            func u32(_ n:Int){withUnsafeBytes(of:UInt32(n).littleEndian){wav.append(contentsOf:$0)}}
            tag("RIFF");u32(36+count*2);tag("WAVEfmt ");u32(16);u16(1);u16(1);u32(22050);u32(44100);u16(2);u16(16);tag("data");u32(count*2)
            var noise=0.0
            for i in 0..<count {
                let t=Double(i)/22050, a=t*freq*pi*2
                noise=noise*0.945+random.d(-1,1)*0.055
                var v=sin(a)*exp(-t*14)
                if name=="pay" && t>0.14 {v=sin(a*1.5)*exp(-(t-0.14)*9)}
                if name=="grind" {v=0.28*sin(a+sin(a*0.02))+noise*2.7+sin(a*2.5)*0.23}
                if name=="hoist" {v=sin(a)*0.48+sin(2*a)*0.27+sin(5*a)*0.07+noise}
                if name=="brush" {v=noise*(1.9+1.6*sin(a))}
                if name=="engine" {v=sin(a)*0.59+sin(a*2)*0.22+sin(a*3)*0.1+noise}
                if name=="wind" || name=="photo" {v=noise*3}
                u16(Int(v*8500))
            }
            if let player=try? AVAudioPlayer(data:wav) {
                if ["wind","engine","grind","hoist","brush"].contains(name) {player.numberOfLoops = -1;player.enableRate=true}
                players[name]=player
            }
        }
    }
    func cue(_ name:String){players[name]?.currentTime=0;players[name]?.play()}
    func update(_ g:Game) {
        let working=g.s.mode == .repair && g.pressed && g.onBlade(g.aimPoint)
        let lift=(g.s.mode == .lift || g.s.mode == .down) && !g.s.ladder
        let moving=lift && ((g.liftAxis>0 && g.s.height<g.farm.h) || (g.liftAxis<0 && g.s.height>0))
        for name in ["wind","engine","grind","hoist","brush"] {
            guard let p=players[name] else {continue}
            let active=name=="wind" || (name=="engine" && g.s.mode == .drive) ||
                (name=="hoist" && moving) || (working && name==(g.toolIndex==1 ? "grind":"brush"))
            if g.panel != .none || g.muted || !active {if p.isPlaying {p.pause()};continue}
            p.volume = name=="wind" ? Float(0.055+g.s.height/700):0.19
            if name=="engine" {p.rate=Float(0.76+abs(g.speed)/31)}
            if !p.isPlaying {p.play()}
        }
    }
}
final class GameWindow:NSWindow {
    var game:Game!,hud:HUD!
    var captured=false
    func capture(_ active:Bool) {
        if active==captured {return}
        captured=active
        if active {
            NSCursor.hide()
            CGAssociateMouseAndMouseCursorPosition(boolean_t(0))
        } else {
            CGAssociateMouseAndMouseCursorPosition(boolean_t(1))
            NSCursor.unhide()
        }
    }
    var buttons:Bool {(game.s.mode == .lift || game.s.mode == .down) && !game.s.ladder}
    func refresh() {capture(isKeyWindow && game.panel == .none && !buttons)}
    override func sendEvent(_ e:NSEvent) {
        guard game != nil, hud != nil else {super.sendEvent(e);return}
        let g=game!
        g.shift=e.modifierFlags.contains(.shift)
        switch e.type {
        case .keyDown:
            if e.modifierFlags.contains(.command) {super.sendEvent(e);return}
            if !e.isARepeat {g.keys.insert(e.keyCode);g.key(e.keyCode);refresh()}
            return
        case .keyUp:g.keys.remove(e.keyCode);return
        case .mouseMoved,.leftMouseDragged,.rightMouseDragged,.leftMouseDown,.leftMouseUp:
            let q=hud.convert(e.locationInWindow,from:nil)
            if e.type == .leftMouseUp {g.pressed=false;g.liftButton=0}
            if g.panel == .graphics {
                if e.type == .leftMouseDown {hud.graphicsClick(q);refresh()}
                return
            }
            if e.type == .leftMouseDown && (g.panel == .intro || g.panel == .pause) && hud.graphicsLink.contains(q) {
                g.openGraphics();return
            }
            if g.panel == .inventory {
                if e.type == .leftMouseDown {
                    let i=Int(floor((q.y-hud.y+111)/42))
                    if q.x>hud.x+30 && q.x<hud.x+316 && toolKeys.indices.contains(i) {
                        g.key(toolKeys[i]);refresh()
                    }
                }
                return
            }
            if g.panel != .none {
                if e.type == .leftMouseDown {
                    if g.panel == .intro && NSRect(x:hud.w*0.072,y:hud.y+112,width:265,height:49).contains(q) ||
                       g.panel != .intro && NSRect(x:hud.x-214,y:hud.y+113,width:428,height:49).contains(q) {
                        g.key(36);refresh();return
                    }
                }
                super.sendEvent(e);return
            }
            if buttons && (e.type == .leftMouseDown || e.type == .leftMouseDragged) {
                g.liftButton=hud.liftDirection(q)
                if g.liftButton != 0 {return}
            }
            if buttons && e.type == .rightMouseDragged {g.look(e.deltaX*0.0033,e.deltaY*0.0033);return}
            if g.inspecting && e.type == .leftMouseDown {g.useInstrument();return}
            if g.s.mode == .repair && e.type == .leftMouseDown {
                g.cursor=g.repairAim;g.pressed=true;g.brush(g.cursor);return
            }
            if captured && e.type != .leftMouseDown && e.type != .leftMouseUp {
                g.look(e.deltaX*0.0033,e.deltaY*0.0033);return
            }
        default: break
        }
        super.sendEvent(e)
    }
}
final class App:NSObject,NSApplicationDelegate,NSWindowDelegate {
    var window:GameWindow!,game:Game!,world:World!,audio:Audio!,timer:Timer!
    var sceneView:SCNView!,applied:Graphics?
    var previous=ProcessInfo.processInfo.systemUptime
    func applicationDidFinishLaunching(_ notification:Notification) {
        let path=FileManager.default.urls(for:.applicationSupportDirectory,in:.userDomainMask)[0].appendingPathComponent("WindWorks/progress.json")
        game=Game(path);world=World();audio=Audio();game.sound={[weak self] name in self?.audio.cue(name)}
        let menu=NSMenu(),item=NSMenuItem()
        menu.addItem(item);item.submenu=NSMenu()
        item.submenu?.addItem(withTitle:"Zakończ WindWorks",action:#selector(NSApplication.terminate(_:)),keyEquivalent:"q")
        NSApp.mainMenu=menu
        let screen=NSScreen.main?.visibleFrame.size ?? NSSize(width:1300,height:840)
        let size=NSSize(width:min(1440,screen.width*0.9),height:min(900,screen.height*0.88))
        let frame=NSRect(origin:.zero,size:size)
        window=GameWindow(contentRect:frame,styleMask:[.titled,.closable,.resizable,.miniaturizable],backing:.buffered,defer:false)
        window.game=game;window.title="WindWorks";window.delegate=self;window.contentMinSize=NSSize(width:830,height:520)
        window.isReleasedWhenClosed=false;window.acceptsMouseMovedEvents=true
        let root=NSView(frame:frame);root.wantsLayer=true;window.contentView=root
        let view=SCNView(frame:frame,options:nil)
        sceneView=view
        view.scene=world.scene;view.pointOfView=world.camera
        game.capturePhoto = { [weak self] code in
            guard let self else {return}
            let cam=self.world.instruments[0]
            cam.isHidden=true
            defer {cam.isHidden=false}
            let image=self.sceneView.snapshot()
            guard let data=image.tiffRepresentation,let rep=NSBitmapImageRep(data:data),
                  let jpg=rep.representation(using:.jpeg,properties:[.compressionFactor:0.91]) else {
                self.game.notify("Nie udało się utworzyć zdjęcia");self.game.s.photo=false;return
            }
            let out=path.deletingLastPathComponent().appendingPathComponent("Zdjecia")
            do {
                try FileManager.default.createDirectory(at:out,withIntermediateDirectories:true)
                try jpg.write(to:out.appendingPathComponent(code+".jpg"),options:.atomic)
            } catch {self.game.s.photo=false;self.game.notify("Błąd zapisu zdjęcia")}
        }
        view.antialiasingMode = .multisampling2X;view.preferredFramesPerSecond=60;view.isPlaying=true
        view.autoresizingMask=[.width,.height];root.addSubview(view)
        let hud=HUD(game,world);hud.frame=frame;hud.wantsLayer=true;hud.autoresizingMask=[.width,.height]
        root.addSubview(hud);window.hud=hud
        window.center();window.makeKeyAndOrderFront(nil);NSApp.activate(ignoringOtherApps:true)
        previous=ProcessInfo.processInfo.systemUptime
        tick()
    }
    func tick() {
        let now=ProcessInfo.processInfo.systemUptime,dt=min(0.05,now-previous);previous=now
        if applied != game.graphics {
            let q=game.graphics
            sceneView.antialiasingMode=q.antialias
            sceneView.preferredFramesPerSecond=q.frameLimit
            timer?.invalidate()
            timer=Timer(timeInterval:1/Double(q.frameLimit),repeats:true){[weak self] _ in self?.tick()}
            RunLoop.main.add(timer,forMode:.common);applied=q
        }
        if window.isMiniaturized {return}
        game.step(dt)
        SCNTransaction.begin();SCNTransaction.animationDuration=0;SCNTransaction.disableActions=true
        world.update(game);SCNTransaction.commit()
        window.hud.needsDisplay=true;window.refresh();audio.update(game)
    }
    func windowDidResignKey(_ notification:Notification) {
        window.capture(false)
        if game.panel == .none {game.show(.pause);game.save()}
        audio.update(game)
    }
    func windowWillClose(_ notification:Notification){window.capture(false);NSApp.terminate(nil)}
    func applicationWillTerminate(_ notification:Notification){window?.capture(false);if game != nil && !game.titleScreen {game?.save()}}
    func applicationShouldTerminateAfterLastWindowClosed(_ sender:NSApplication)->Bool {true}
}

#if CHECK
try tests()
#else
if CommandLine.arguments.contains("--check-scene") {
    let game=Game(),world=World()
    game.key(36)
    world.update(game)
    let count=world.scene.rootNode.childNodes.compactMap{$0.geometry?.firstMaterial}.count
    guard count>=9,world.camera.camera != nil else {exit(1)}
    print("SceneKit OK • \(count) meshes • \(farms.count) jobs")
    exit(0)
}
let app=NSApplication.shared
let delegate=App()
app.delegate=delegate
app.setActivationPolicy(.regular)
app.run()
#endif
