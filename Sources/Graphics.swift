import SceneKit

struct Graphics:Codable,Equatable {
    var shadows=2,aa=1,ao=1,range=2,grass=1,fps=1
    static let profiles=[Graphics(shadows:0,aa:0,ao:0,range:0,grass:0,fps:0),
                         Graphics(shadows:1,aa:1,ao:0,range:1,grass:1,fps:1),
                         Graphics(),Graphics(shadows:3,aa:2,ao:1,range:2,grass:1,fps:2)]
    static let names=["Oszczędny","Średni","Wysoki","Ultra"]
    static let fields=[\Graphics.shadows,\.aa,\.ao,\.range,\.grass,\.fps]
    static let titles=["Cienie","Wygładzanie krawędzi","Cienie kontaktowe (AO)","Zasięg widzenia","Trawa przy drogach","Limit klatek"]
    static let choices=[["Wył.","Niskie","Wysokie","Ultra"],["Wył.","MSAA 2×","MSAA 4×"],["Wył.","Wł."],["600 m","1200 m","2700 m"],["Wył.","Wł."],["30 FPS","60 FPS","120 FPS"]]
    var valid:Bool {Self.fields.indices.allSatisfy{ Self.choices[$0].indices.contains(self[keyPath:Self.fields[$0]]) }}
    var frameLimit:Int {[30,60,120][fps]}
    var antialias:SCNAntialiasingMode {[.none,.multisampling2X,.multisampling4X][aa]}
    var profile:Int? {Self.profiles.firstIndex(of:self)}
}
extension Game {
    var graphicsFile:URL? {file?.deletingLastPathComponent().appendingPathComponent("graphics.json")}
    func openGraphics() {settingsParent=panel;show(.graphics);settingsRow=0}
    func adjustGraphics(_ row:Int,_ delta:Int) {
        settingsRow=row
        if row==0 {
            graphics=Graphics.profiles[((graphics.profile ?? 1)+delta+4)%4]
        } else {
            let field=Graphics.fields[row-1],n=Graphics.choices[row-1].count
            graphics[keyPath:field]=(graphics[keyPath:field]+n+delta)%n
        }
        if let file=graphicsFile {
            do {
                try FileManager.default.createDirectory(at:file.deletingLastPathComponent(),withIntermediateDirectories:true)
                try JSONEncoder().encode(graphics).write(to:file,options:.atomic)
            } catch {notify("Błąd zapisu ustawień")}
        }
    }
    func graphicsKey(_ n:UInt16) {
        switch n {
        case 53,36,76,5:show(settingsParent)
        case 126,13:settingsRow=(settingsRow+6)%7
        case 125,1:settingsRow=(settingsRow+1)%7
        case 123,0:adjustGraphics(settingsRow,-1)
        case 124,2:adjustGraphics(settingsRow,1)
        default:break
        }
    }
    var titleScreen:Bool {panel == .intro || (panel == .graphics && settingsParent == .intro)}
}
extension World {
    func configure(_ quality:Graphics) {
        guard quality != lastQuality else {return}
        lastQuality=quality
        let l=sunNode.light!
        let q=quality.shadows,resolution=[512.0,1024,2048,3072][q]
        l.castsShadow=q>0
        l.shadowMapSize=CGSize(width:resolution,height:resolution)
        l.shadowCascadeCount=[1,1,3,3][q];l.shadowSampleCount=[1,3,8,12][q]
        l.maximumShadowDistance=[0,95,220,320][q]
        camera.camera?.screenSpaceAmbientOcclusionIntensity=quality.ao==0 ? 0:0.82
        let range=[600.0,1200,2700][quality.range]
        camera.camera?.zFar=range
        scene.fogStartDistance=min(180,range*0.24);scene.fogEndDistance=min(1720,range*0.95)
        grassNode.isHidden=quality.grass==0
    }
}
extension HUD {
    var graphicsLink:NSRect {
        game.panel == .intro ? NSRect(x:w*0.072,y:y+169,width:265,height:35):
            NSRect(x:x+27,y:y-102,width:184,height:37)
    }
    func graphicsMenu() {
        let a=x-278,b=y-235,q=game.graphics
        paint(0,0,w,h,ink,0,0.55);paint(a,b,556,470,ink,22,0.98)
        label("Grafika",a+28,b+21,28,white,.bold)
        label("Zapis automatyczny",a+526,b+35,13,mint,.semibold,1)
        for i in 0...6 {
            let top=b+76+Double(i)*44
            let active=game.settingsRow==i
            let name=i==0 ? "Profil jakości":Graphics.titles[i-1]
            let value=i==0 ? (q.profile.map{Graphics.names[$0]} ?? "Własny"):Graphics.choices[i-1][q[keyPath:Graphics.fields[i-1]]]
            paint(a+22,top,512,39,active ? teal:0x153748,8)
            label(name,a+38,top+9,16,white,.semibold)
            for k in [338.0,507] {
                label(k==338 ? "‹":"›",a+k,top+2,25,mint,.bold,0.5)
            }
            label(value,a+422,top+10,15,i==0 ? mint:white,.bold,0.5)
        }
        label("↑ ↓   Wiersz    •    ← →   Zmiana",a+30,b+411,14,mist)
        paint(a+354,b+397,178,48,mint,12)
        label("Wróć   Esc",a+443,b+411,16,ink,.bold,0.5)
    }
    func graphicsClick(_ p:NSPoint) {
        let row=Int(floor((p.y-y+159)/44))
        if (0...6).contains(row) && abs(p.x-x)<256 {
            if p.x<x+30 {game.settingsRow=row}
            else {game.adjustGraphics(row,p.x<x+144 ? -1:1)}
        } else if NSRect(x:x+76,y:y+162,width:178,height:48).contains(p) {game.graphicsKey(53)}
    }
}
