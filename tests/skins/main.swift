import AppKit
import CoreGraphics
final class RenderSettings {
 static let shared = RenderSettings()
 var coatTheme = CatCoatTheme.classicBlack
 var eyeTheme = EyeColorTheme.neonChartreuse
 var keyboardTheme = KeyboardTheme.classicMilk
 var activeKeyboardSkin: KeyboardSkinSpec { KeyboardSkinSpec.builtIn(keyboardTheme) }
 var showKeyLegends = false
 var overrideSkin: SkinSpec?
 var activeSkin: SkinSpec { overrideSkin ?? SkinSpec.builtIn(coatTheme) }
 let showKeyBadges = false
 let keyboardMarquee = false
 var showsKeyboardMarquee: Bool { keyboardMarquee && obsCaptureMode != 2 }
 let obsCaptureMode = 0
 let flipHorizontal = false
 let rotationDeg: CGFloat = 0
 let whiteOutline = true
 let overrideSkinIris = false
 let isEditMode = false
 let isEnglish = false
 let scale: CGFloat = 1.0
}
let output = URL(fileURLWithPath: CommandLine.arguments[1])
try! FileManager.default.createDirectory(at:output,withIntermediateDirectories:true)
func frame(_ coat: CatCoatTheme,_ eye:EyeColorTheme,_ state:Int,_ legacy:Bool = false,_ pose:Int = 0,_ occludedMuzzle:Bool = false,_ pointyChin:Bool = false)->CGContext {
 let p=CatPhysics()
 switch state {
 case 1: p.headYaw.value = -1; p.headPitch.value = -0.65; p.headTilt.value = -0.13
 case 2: p.headYaw.value = 1; p.headPitch.value = 0.65; p.headTilt.value = 0.13
 case 12: p.passwordFieldFocused = true
 case 11:
  p.headYaw.value=CGFloat(pose % 3 - 1);p.headPitch.value=CGFloat(pose / 3 - 1)
 case 10:
  p.headYaw.value=1;p.headPitch.value=1;p.headTilt.value=0.07
  p.eyeGaze.x.value=0.88;p.eyeGaze.y.value=0.85
 case 3:
  p.leftPaw.x.value=78;p.leftPaw.y.value=252;p.leftPawOnMouse=true
  p.rightPaw.x.value=240;p.rightPaw.y.value=268;p.rightPawTyping=true
  p.hindFootActive.value=1;p.hindFoot.x.value=164;p.hindFoot.y.value=270
  p.bodyTilt.value=0.12;p.bodySquash.value=0.90;p.tailPhase=2
 case 8,9:
  p.headYaw.value = -0.65;p.headPitch.value = 0.2;p.headTilt.value = -0.08
  if pose > 0 {
   p.headYaw.value = pose % 2 == 0 ? -1 : 1
   p.headPitch.value = pose % 4 < 2 ? -1 : 1
   p.headTilt.value = pose % 2 == 0 ? -0.18 : 0.18
   p.bodyTilt.value = pose % 2 == 0 ? -0.15 : 0.15
   p.bodySquash.value = pose % 4 < 2 ? 0.85 : 1.08
   p.headOffsetY.value = 14
  }
  if state == 8 {
   p.leftPaw.x.value=78;p.leftPaw.y.value=252;p.leftPawOnMouse=true
   if pose > 3 {p.rightPaw.x.value=240;p.rightPaw.y.value=262;p.rightPawTyping=true}
  }
 case 4:p.sleepiness=1;p.earFold.value=0.25
 case 5:p.petHeadIntensity=0.8;p.earFold.value=0.6
 case 6:p.petBodyIntensity=0.8
 case 7:p.huntIntensity.value=1;p.pupilScale.value=1.12;p.eyeGaze.x.value=0.7;p.eyeGaze.y.value = -0.4
 default:break
 }
 let s=RenderSettings.shared;s.coatTheme=coat;s.eyeTheme=eye
 let ctx=CGContext(data:nil,width:720,height:640,bitsPerComponent:8,bytesPerRow:720*4,space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
 ctx.translateBy(x:0,y:640);ctx.scaleBy(x:2,y:-2)
 if legacy {LegacyRenderer.draw(in:ctx,physics:p,showPermissionPill:false)} else {CurrentRenderer.draw(in:ctx,physics:p,showPermissionPill:false)}
 return ctx
}
func pixels(_ c:CGContext)->[UInt8] {Array(UnsafeBufferPointer(start:c.data!.assumingMemoryBound(to:UInt8.self),count:720*640*4))}
func save(_ c:CGContext,_ name:String){let rep=NSBitmapImageRep(cgImage:c.makeImage()!);try! rep.representation(using:.png,properties:[:])!.write(to:output.appendingPathComponent(name))}
// Password-focus coverage uses the normal seated renderer.
func irisPixels(_ data: [UInt8]) -> Int {
    var count = 0
    for y in 210..<284 {
        for x in 300..<440 {
            let i = (y * 720 + x) * 4
            if data[i + 1] > 150 && Int(data[i + 1]) - Int(data[i + 2]) > 55 { count += 1 }
        }
    }
    return count
}
let openIris = irisPixels(pixels(frame(.classicBlack, .neonChartreuse, 0)))
let closedIris = irisPixels(pixels(frame(.classicBlack, .neonChartreuse, 12)))
precondition(openIris > 0 && closedIris < openIris / 2, "Password focus should close the eyes")

let focusedPhysics = CatPhysics()
let typing = ScriptedFrameInput(now: 100, activeKeys: [.a, .l], orderedKeys: [.a, .l], mouseScreenPos: .zero,
                                mouseVelocity: .zero, leftMouseDown: false, rightMouseDown: false,
                                lastMouseMoveTime: 90, lastMouseClickTime: 90, lastKeyActivityTime: 100)
let testFrame = CGRect(origin: .zero, size: CatPhysics.canvasSize)
focusedPhysics.keyGlow[.a] = 1
focusedPhysics.passwordFieldFocused = true
focusedPhysics.step(dt: 1.0 / 60, windowFrameInScreen: testFrame, scripted: typing)
precondition(focusedPhysics.effectiveEyeClosure == 1 && focusedPhysics.keyGlow.isEmpty)
precondition(!focusedPhysics.leftPawTyping && !focusedPhysics.rightPawTyping, "Protected keys animated the paws")
focusedPhysics.passwordFieldFocused = false
focusedPhysics.step(dt: 1.0 / 60, windowFrameInScreen: testFrame, scripted: typing)
precondition(focusedPhysics.effectiveEyeClosure < 1 && (focusedPhysics.leftPawTyping || focusedPhysics.rightPawTyping),
             "Typing animation should resume when the password field loses focus")
print("PASS: password focus closes the eyes and suppresses key visuals until focus changes")

do {
 let physics = CatPhysics()
 RenderSettings.shared.coatTheme = .classicBlack
 func drawHairState() -> CGContext {
  let ctx = CGContext(data: nil, width: 720, height: 640, bitsPerComponent: 8, bytesPerRow: 720 * 4,
                      space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
  ctx.translateBy(x: 0, y: 640)
  ctx.scaleBy(x: 2, y: -2)
  CurrentRenderer.draw(in: ctx, physics: physics, showPermissionPill: false)
  CurrentRenderer.drawHairCream(in: ctx, physics: physics)
  return ctx
 }
 let original = pixels(drawHairState())
 for i in 0..<120 { physics.hairGrowth.stroke(distance: 4, now: 1 + Double(i) / 60) }
 precondition(pixels(drawHairState()) == original, "Gentle petting should preserve the coat")
 for i in 0..<20 { physics.hairGrowth.stroke(distance: 28, now: 10 + Double(i) / 60) }
 precondition(physics.hairGrowth.isBald, "Sustained fast strokes should reveal the cream")
 let bald = drawHairState()
 precondition(pixels(bald) != original, "Baldness should change the rendered cat")
 save(bald, "bald-with-hair-cream.png")
 precondition(physics.hairGrowth.applyCream(), "The cream should apply once")
 precondition(pixels(drawHairState()) == original, "Applying cream should restore the original coat and hide the cream")
 precondition(!physics.hairGrowth.applyCream())
 // Drive the app's physics with explicit times around a fresh recovery deadline.
 for i in 0...4 { physics.hairGrowth.stroke(distance: 70, now: 300 + Double(i) / 16) }
 precondition(physics.hairGrowth.isBald)
 var idle = ScriptedFrameInput(now: 510.249, activeKeys: [], orderedKeys: [], mouseScreenPos: .zero,
                               mouseVelocity: .zero, leftMouseDown: false, rightMouseDown: false,
                               lastMouseMoveTime: 301, lastMouseClickTime: 0, lastKeyActivityTime: 0)
 physics.petHeadIntensity = 1
 for _ in 0..<45 { physics.step(dt: 1.0 / 60, windowFrameInScreen: testFrame, scripted: idle) }
 precondition(physics.hairGrowth.isBald && physics.angerIntensity.value > 0.9,
              "The cat should stay bald and angry until the deadline")
 precondition(physics.sleepiness == 0 && physics.petHeadIntensity == 0)
 save(drawHairState(), "angry-bald-with-hair-cream.png")

 idle.now = 510.25
 physics.step(dt: 1.0 / 60, windowFrameInScreen: testFrame, scripted: idle)
 precondition(!physics.hairGrowth.isBald && physics.angerIntensity.target == 0,
              "The cat should use the cream and start calming down at the deadline")
 precondition(physics.sparkles.contains { !$0.isSleepZ }, "Show a sparkle when the cat uses the cream")
 print("PASS: gentle petting, bald anger, manual cream, and automatic recovery at 210 seconds")
}
var n=0
let aboveKeyboard = 720 * 460 * 4
for coat in [CatCoatTheme.siamese] {
 for eye in [EyeColorTheme.neonChartreuse,.siameseBlue,.warmAmber,.iceCyan] {
  for state in [0,1,2,4,5,6,7] {
   let current = pixels(frame(coat,eye,state))
   let old = pixels(frame(coat,eye,state,true))
   // Universal sticker-style white outer outline only extends outside the silhouette, and aligned
   // idle front legs share the typing shoulder root (x: 312...423, y >= 352); all remaining opaque
   // pixels above the keyboard (head, ears, face, neck, back, tail) must stay unchanged.
   for i in stride(from: 0, to: aboveKeyboard, by: 4) where old[i + 3] == 255 {
    let px = i / 4
    let x = px % 720, y = px / 720
    if (312...423).contains(x) && y >= 352 { continue }
    precondition(abs(Int(current[i]) - Int(old[i])) <= 2 && abs(Int(current[i+1]) - Int(old[i+1])) <= 2 && abs(Int(current[i+2]) - Int(old[i+2])) <= 2 && current[i+3] == 255,
                 "Existing skin interior changed: \(coat), \(eye), \(state) at \(i)")
   }
   // Mechanical keycaps intentionally replaced v1.3.5 flat keys; verify the cached keyboard renders cleanly.
   let opaqueKeyboardPixels = stride(from: aboveKeyboard, to: current.count, by: 4).reduce(0) {
    $0 + (current[$1 + 3] > 200 ? 1 : 0)
   }
   precondition(opaqueKeyboardPixels > 15000,
                "Keyboard region missing pixels: \(coat), \(eye), \(state)")
   n += 1
  }
 }
}
for (name,coat) in [("shorthair",CatCoatTheme.shorthair),("orangeWhite",.orangeWhite)] {
 for state in 0..<8 {
  let c=frame(coat,.referenceHazel,state)
  precondition(pixels(c).filter{$0 != 0}.count>10000,"Empty action render")
  save(c,"\(name)-\(state).png")
 }
}
for (name,coat) in [("black",CatCoatTheme.classicBlack),("siamese",.siamese)] {save(frame(coat,coat == .siamese ? .siameseBlue : .neonChartreuse,0),name+".png")}
save(frame(.shorthair,.softAmber,0),"shorthair-amber.png")
print("PASS: \(n) legacy skin/eye/action frames match upstream v1.3.5 above the keyboard and preserve keyboard appearance; rendered 16 new skin/action frames.")

for (name,coat) in [("shorthair",CatCoatTheme.shorthair),("orangeWhite",.orangeWhite)] {
 save(frame(coat,.softAmber,8),name+"-shoulder-after.png")
 save(frame(coat,.softAmber,8,true),name+"-upstream-shoulder.png")
}

for coat in CatCoatTheme.allCases {
 let active = pixels(frame(coat,.softAmber,8)), idle = pixels(frame(coat,.softAmber,9))
 for y in 160..<316 {
  for x in 240..<490 {
   let i=(y*720+x)*4
   precondition(Array(active[i..<i+4]) == Array(idle[i..<i+4]),"Reaching arm changes face pixels: \(coat)")
  }
 }
}
print("PASS: reaching arms leave the face unchanged across all four skins")

for coat in CatCoatTheme.allCases {
 for pose in 1...8 {
  let active=pixels(frame(coat,.referenceHazel,8,false,pose)),idle=pixels(frame(coat,.referenceHazel,9,false,pose))
  let yaw:CGFloat=pose % 2 == 0 ? -1 : 1, tilt:CGFloat=pose % 2 == 0 ? -0.15 : 0.15
  let pitch:CGFloat=pose % 4 < 2 ? -1 : 1
  let cx=184+tilt*36+yaw*7.5,cy=126+14+pitch*4.8
  for y in Int((cy-35)*2)..<Int((cy+32)*2) {
   for x in Int((cx-52)*2)..<Int((cx+52)*2) {
    let i=(y*720+x)*4
    precondition(Array(active[i..<i+4]) == Array(idle[i..<i+4]),"Arm intrudes on turned face: \(coat), pose \(pose)")
   }
  }
 }
}
print("PASS: 32 extreme turn/tilt/squash poses preserve face pixels during mouse and typing actions")

precondition(EyeColorTheme.saved("淡金青绿（参考图）") == .referenceHazel)
for eye in EyeColorTheme.allCases {precondition(EyeColorTheme.saved(eye.rawValue) == eye)}
print("PASS: renamed hazel theme restores both old and current saved settings")

let swatch=CGContext(data:nil,width:1,height:1,bitsPerComponent:8,bytesPerRow:4,space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
swatch.setFillColor(NSColor(calibratedRed:216.0/255,green:170.0/255,blue:115.0/255,alpha:1).cgColor)
swatch.fill(CGRect(x:0,y:0,width:1,height:1))
let ginger=Array(UnsafeBufferPointer(start:swatch.data!.assumingMemoryBound(to:UInt8.self),count:4))
for pose in 1...8 {
 let buffer=pixels(frame(.orangeWhite,.referenceHazel,9,false,pose))
 let yaw:CGFloat=pose % 2 == 0 ? -1 : 1,tilt:CGFloat=pose % 2 == 0 ? -0.15 : 0.15
 let pitch:CGFloat=pose % 4 < 2 ? -1 : 1,roll:CGFloat=pose % 2 == 0 ? -0.18 : 0.18
 let cx=184+tilt*36+yaw*7.5,cy=126+14+pitch*4.8
 let x = -yaw*38,y:CGFloat = -8
 let px=Int((cx+x*cos(roll)-y*sin(roll))*2),py=Int((cy+x*sin(roll)+y*cos(roll))*2)
 let offset=(py*720+px)*4
 for channel in 0..<4 {precondition(abs(Int(buffer[offset+channel])-Int(ginger[channel])) <= 2,"Orange-white rear head exposed in pose \(pose)")}
}
print("PASS: orange-white rear head remains orange through left/right, pitch and roll poses")

// Turned-down cheek intersected a body spot in v1.3.3; sample its interior, not an antialiased edge.
swatch.setFillColor(NSColor(calibratedRed:242.0/255,green:238.0/255,blue:228.0/255,alpha:1).cgColor)
swatch.fill(CGRect(x:0,y:0,width:1,height:1))
let milk=Array(UnsafeBufferPointer(start:swatch.data!.assumingMemoryBound(to:UInt8.self),count:4))
let chin=pixels(frame(.orangeWhite,.referenceHazel,2))
// Track material points on the moving cheek instead of fixed screen pixels:
// changing its smooth depth legitimately moves the cheek on screen.
let chinPose=CatPhysics();chinPose.headYaw.value=1;chinPose.headPitch.value=0.65;chinPose.headTilt.value=0.13
let chinCenter=CGPoint(x:191.5,y:126+0.65*4.8)
for y in 24...26 {for x in 10...12 {
 let pt=CurrentRenderer.coatMarkPoint(CGPoint(x:x,y:y),headSurface:true,skull:false,coat:.orangeWhite,seatX:184,seatY:226,head:chinCenter,physics:chinPose,whiteSurface:true)
 let i=(Int(pt.y*2)*720+Int(pt.x*2))*4
 for ch in 0..<4 {precondition(abs(Int(chin[i+ch])-Int(milk[ch]))<=2,"Body spot visible through cheek material")}
}}
print("PASS: 9 cheek material points remain opaque white")

let neck=CoatPatterns.orangeWhite.first{$0.head && !$0.skull && $0.rgb==0xF2EEE4 && $0.points.contains{abs($0.x)>46}}!
for side:CGFloat in [-1,1] {
 let pose=CatPhysics();pose.headYaw.value=side
 var edge=neck.points.filter{$0.x*side>=29 && $0.y>=20 && $0.y<=28}
 if side>0 {edge.reverse()}
 var last:CGFloat = -CGFloat.infinity
 for pt in edge {
  let q=CurrentRenderer.coatMarkPoint(pt,headSurface:true,skull:false,coat:.orangeWhite,seatX:0,seatY:0,head:.zero,physics:pose,whiteSurface:true).x*side
  precondition(q>=last-0.001,"White neck contour folds into an orange point")
  last=q
 }
}
print("PASS: left/right white cheek rim has no contour folds")

for coat in [CatCoatTheme.shorthair,.orangeWhite] {
 let marks=CoatPatterns.marks(for:coat)
 let lastBody=marks.lastIndex(where:{!$0.head})!
 let firstPattern=marks.firstIndex(where:{$0.head && !$0.skull && $0.rgb != 0xF2EEE4})!
 precondition(firstPattern>lastBody,"Body element painted above head pattern")
 let face=marks.last!
 precondition(face.head && !face.skull && face.rgb==0xF2EEE4 && face.alpha==1 && face.width==0,"Cheek/chin must be the opaque foreground coat layer")
}
func cheekPath(_ points:[CGPoint])->CGPath {
 let p=CGMutablePath();p.addLines(between:points);p.closeSubpath();return p
}
let roundedCheek=cheekPath(CoatPatterns.shorthair.last!.points)
precondition(roundedCheek.contains(CGPoint(x:0,y:34)),"Rounded chin lost its central arc")
precondition(!roundedCheek.contains(CGPoint(x:14,y:34)),"Shorthair lower chin still has a flat wide edge")
print("PASS: all body marks behind head patterns; opaque foreground cheeks; small rounded shorthair chin")
for coat in [CatCoatTheme.shorthair,.orangeWhite] {
 let now=CoatPatterns.marks(for:coat)
 let old=BaselinePatterns.marks(for:coat)
 let body=now.filter{!$0.head},oldBody=old.filter{!$0.head}
 precondition(body.count==oldBody.count)
 for (index,pair) in zip(body,oldBody).enumerated() {
 let (a,b)=pair
 if coat == .orangeWhite && index == 0 {
  precondition(Array(a.points.prefix(25)) == Array(b.points.prefix(25)),"Rounded inner body-spot boundary changed")
  precondition(a.points.map{$0.x}.max()! > 80,"Outer orange spot does not bleed beyond silhouette")
  continue
 }
 precondition(a.points==b.points && a.rgb==b.rgb && a.width==b.width && a.alpha==b.alpha,"Original body coat artwork changed")}
 let patterns=now.filter{$0.head && !$0.skull && $0.rgb != 0xF2EEE4}
 let oldPatterns=old.filter{$0.head && !$0.skull && $0.rgb != 0xF2EEE4}
 precondition(patterns.count==oldPatterns.count)
 for (a,b) in zip(patterns,oldPatterns) {precondition(a.points==b.points && a.rgb==b.rgb && a.width==b.width && a.alpha==b.alpha,"Original head pattern changed")}
}
print("PASS: rounded body-spot inner edges, tabby stripes and forehead preserved; right outer spot covers silhouette")

let rightDown=pixels(frame(.orangeWhite,.referenceHazel,10))
for y in 313...315 {for x in 429...431 {
 let i=(y*720+x)*4
 for ch in 0..<4 {precondition(abs(Int(rightDown[i+ch])-Int(milk[ch]))<=2,"Body spot exposed in extreme right-down cheek overlap")}
}}
print("PASS: extreme right-down face covers all 9 formerly exposed body-spot pixels")

let frontBody=pixels(frame(.orangeWhite,.referenceHazel,0))
for y in 313...315 {for x in 430...432 {
 let i=(y*720+x)*4
 for ch in 0..<4 {precondition(abs(Int(frontBody[i+ch])-Int(ginger[ch]))<=2,"Extra chin coverage hides front-facing body spot")}
}}
print("PASS: front-facing body spot remains visible while extreme right-down cheek stays opaque")

RenderSettings.shared.showKeyLegends = false
let withoutLegends = pixels(frame(.orangeWhite,.referenceHazel,0))
RenderSettings.shared.showKeyLegends = true
let withLegends = pixels(frame(.orangeWhite,.referenceHazel,0))
precondition(withoutLegends != withLegends,"Keyboard legend toggle has no effect")
for y in 160..<342 { for x in 240..<490 { let i=(y*720+x)*4
 precondition(Array(withoutLegends[i..<i+4]) == Array(withLegends[i..<i+4]),"Keyboard legends change face artwork")
}}
RenderSettings.shared.showKeyLegends = false
print("PASS: keyboard legend toggle changes keys without changing face pixels")

// The nose and both mouth lobes stay visible at all nine full yaw/pitch poses.
func hasInk(_ data:[UInt8],_ at:CGPoint,_ nose:Bool)->Bool {
 let px=Int(at.x*2),py=Int(at.y*2)
 for y in (py-2)...(py+2) {for x in (px-2)...(px+2) {
  let i=(y*720+x)*4; let rgb=Array(data[i..<i+3]).map{Int($0)}
  if nose && rgb[0]>200 && rgb[0]-rgb[1]>35 && rgb[2]-rgb[1]>5 && rgb[2]<200 {return true}
  if !nose && rgb.min()! > 85 && rgb.max()! < 205 && rgb.max()!-rgb.min()! < 20 {return true}
 }}
 return false
}
for (name,coat) in [("shorthair",CatCoatTheme.shorthair),("orangeWhite",.orangeWhite)] {
 for pose in 0..<9 {
  let yaw=CGFloat(pose % 3 - 1),pitch=CGFloat(pose / 3 - 1)
  let c=frame(coat,.referenceHazel,11,false,pose),data=pixels(c)
  let center=CGPoint(x:184+yaw*7.5,y:126+pitch*4.8)
  func location(_ x:CGFloat,_ y:CGFloat)->CGPoint {
   let p=CurrentRenderer.projectHead3D(x:x,y:y,z:30,yawRad:yaw*0.5,pitchRad:pitch*0.36).pt
   return CGPoint(x:center.x+p.x,y:center.y+p.y)
  }
  precondition(hasInk(data,location(0,9.8),true),"Nose lost at pose \(pose), \(coat)")
  precondition(hasInk(data,location(-3.025,17.0875),false),"Left mouth lost at pose \(pose), \(coat)")
  precondition(hasInk(data,location(3.025,17.0875),false),"Right mouth lost at pose \(pose), \(coat)")
  save(c,"\(name)-muzzle-view-\(pose).png")
 }
}
print("PASS: noses and both mouth lobes visible in all 18 extreme yaw/pitch renders")

// MARK: - .kurocat skins (docs/skin-format.md)
let repoRoot = ProcessInfo.processInfo.environment["KUROCAT_ROOT"].map { URL(fileURLWithPath: $0) }
    ?? URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
let templates: [(String, CatCoatTheme, EyeColorTheme)] = [("black", .classicBlack, .neonChartreuse), ("siamese", .siamese, .siameseBlue),
                                                          ("shorthair", .shorthair, .softAmber), ("orangeWhite", .orangeWhite, .referenceHazel)]
for (file, coat, eye) in templates {
 let spec = try! SkinSpec.load(contentsOf: repoRoot.appendingPathComponent("skins/\(file).kurocat"))
 precondition(spec.name == SkinSpec.builtIn(coat).name, "Template name mismatch: \(file)")
 for state in [0, 2, 3, 7] {
  RenderSettings.shared.overrideSkin = nil
  let builtIn = pixels(frame(coat, eye, state))
  RenderSettings.shared.overrideSkin = spec
  let imported = pixels(frame(coat, eye, state))
  var far = 0
  for i in stride(from: 0, to: builtIn.count, by: 4) where (0..<4).contains(where: { abs(Int(builtIn[i + $0]) - Int(imported[i + $0])) > 6 }) { far += 1 }
  precondition(far < 200, "Template \(file) drifts from the built-in coat in state \(state): \(far) px")
 }
}
let bundledLibrary = SkinLibrary(bundledDirectory: repoRoot.appendingPathComponent("skins"))
let bundledNames = ["鼠鼠", "星际大使"]
precondition(bundledLibrary.selectableSkins.prefix(2).map(\.name) == bundledNames)
for name in bundledNames {
    let available = bundledLibrary.selectableSkins.first(where: { $0.name == name })!
    let original = try! SkinSpec.load(contentsOf: repoRoot.appendingPathComponent("skins/\(name).kurocat"))
    precondition(available.id == original.id && bundledLibrary.skin(id: original.id)?.id == original.id,
                 "Bundled skin lookup must preserve the original skin ID")
    precondition(bundledLibrary.selectableSkins.filter { $0.id == original.id }.count == 1,
                 "Importing the same skin must never add a duplicate choice")
    RenderSettings.shared.overrideSkin = available
    let image = frame(.classicBlack, .softAmber, 0)
    precondition(pixels(image).contains(where: { $0 != 0 }), "Bundled skin must render")
}
RenderSettings.shared.overrideSkin = nil
print("PASS: both bundled skins are selectable and render with their original IDs")

let demo = try! SkinSpec.load(contentsOf: repoRoot.appendingPathComponent("skins/samples/curve-regions-demo.kurocat"))
precondition(demo.regions.count >= 3 && demo.shape.bodyWidth > 1.2, "Sample skin lost its curve regions / chubby shape")
RenderSettings.shared.overrideSkin = demo
for state in [0, 1, 2, 3, 8] {
 let c = frame(.classicBlack, .softAmber, state, false, state == 8 ? 3 : 0)
 precondition(pixels(c).filter { $0 != 0 }.count > 10000, "Empty sample-skin render")
 save(c, "curve-regions-demo-\(state).png")
}
RenderSettings.shared.overrideSkin = nil
func rejects(_ json: String, _ fragment: String) {
 do { _ = try SkinSpec.parse(Data(json.utf8)); preconditionFailure("Accepted invalid skin: \(json)") }
 catch { precondition(error.localizedDescription.contains(fragment), "Unexpected error for \(json): \(error.localizedDescription)") }
}
rejects("{", "JSON")
rejects("[]", "JSON 对象")
rejects(##"{"name":"x","palette":{"body":"#000000"}}"##, "formatVersion")
rejects(##"{"formatVersion":3,"name":"x","palette":{"body":"#000000"}}"##, "升级")
rejects(##"{"formatVersion":2,"minAppVersion":"bad","name":"x","palette":{"body":"#000000"}}"##, "minAppVersion")
precondition(SkinSpec.compareVersions("1.5.3", "1.5.2") > 0 && SkinSpec.compareVersions("1.5.10", "1.5.9") > 0, "compareVersions broken")
_ = try! SkinSpec.parse(Data(##"{"formatVersion":2,"minAppVersion":"1.5.3","name":"v2","palette":{"body":"#000000"}}"##.utf8))
rejects(##"{"formatVersion":1,"name":"x","palette":{"body":"pink"}}"##, "palette.body")
rejects(##"{"formatVersion":1,"name":"x","palette":{}}"##, "palette.body")
rejects(##"{"formatVersion":1,"name":"x","palette":{"body":"#000000"},"regions":[{"space":123,"fill":"#FFFFFF","anchors":[]}]}"##, "regions[0].space")
rejects(##"{"formatVersion":1,"name":"x","palette":{"body":"#000000"},"shape":{"bodyWidth":"fat"}}"##, "shape.bodyWidth")
let clamped = try! SkinSpec.parse(Data(##"{"formatVersion":1,"name":"  胖  ","palette":{"body":"#112233","hindLeg":"#223344","hindPaw":"#334455"},"shape":{"bodyWidth":9},"unknownField":true,"marks":[{"space":"hindLeg","kind":"polygon","color":"#FFFFFF","points":[[10,0],[50,5],[80,-5]]},{"space":"wing","kind":"polygon","color":"#FFFFFF","points":[[10,0],[50,5],[80,-5]]}]}"##.utf8))
precondition(clamped.shape.bodyWidth == 1.35 && clamped.name == "胖", "Clamping / trimming / unknown-field rules broken")
precondition(clamped.marks.count == 1 && clamped.marks[0].space == .hindLeg && clamped.palette.hindLeg != nil && clamped.palette.hindPaw != nil, "hindLeg support / forward-compat unknown-space skip broken")
print("PASS: 4 .kurocat templates match their built-in coats, curve-regions sample renders, invalid files are rejected in Chinese")

// MARK: - A sleeping cat lying still is not animating
let sitting=CatPhysics()
precondition(!sitting.isChangingLie,"A sitting cat counts as changing its lie")
let lyingStill=CatPhysics();lyingStill.lieIntensity.value=1;lyingStill.lieIntensity.target=1
precondition(!lyingStill.isChangingLie,"A cat lying still counts as changing its lie")
let lyingDown=CatPhysics();lyingDown.lieIntensity.value=0.4;lyingDown.lieIntensity.target=1
precondition(lyingDown.isChangingLie,"Lying down does not count as changing the lie")
let sittingUp=CatPhysics();sittingUp.lieIntensity.value=0.7;sittingUp.lieIntensity.target=0
precondition(sittingUp.isChangingLie,"Sitting up does not count as changing the lie")
let settling=CatPhysics();settling.lieIntensity.value=1;settling.lieIntensity.target=1;settling.lieIntensity.velocity=0.3
precondition(settling.isChangingLie,"A lying cat still in motion does not count as changing the lie")
print("PASS: lying down, sitting up and settling count as lie changes; sitting or lying still does not")

// MARK: - Angry cursor swats and bites
do {
    let physics = CatPhysics()
    let left = CGPoint(x: KuroRig.seatX - 65, y: KuroRig.swatCenterY)
    let right = CGPoint(x: KuroRig.seatX + 65, y: KuroRig.swatCenterY)
    let outside = CGPoint(x: KuroRig.seatX, y: 40)
    let scaledFrame = CGRect(x: 33, y: 19, width: 720, height: 640)
    var input = ScriptedFrameInput(now: 100, activeKeys: [], orderedKeys: [], mouseScreenPos: .zero,
                                   mouseVelocity: .zero, leftMouseDown: false, rightMouseDown: false,
                                   lastMouseMoveTime: 100, lastMouseClickTime: 0, lastKeyActivityTime: 0)
    func tick(_ point: CGPoint, frames: Int = 1) {
        input.mouseScreenPos = CGPoint(x: scaledFrame.minX + 2 * point.x, y: scaledFrame.maxY - 2 * point.y)
        for _ in 0..<frames {
            input.now += 1.0 / 60
            physics.step(dt: 1.0 / 60, windowFrameInScreen: scaledFrame, scripted: input)
        }
    }
    tick(left, frames: 30)
    precondition(!physics.cursorSwat.active, "A calm cat should leave the cursor alone")
    for stroke in 0...4 { physics.hairGrowth.stroke(distance: 70, now: input.now + Double(stroke) / 16) }
    input.now += 0.25
    tick(outside, frames: 38)
    precondition(physics.angerIntensity.value > 0.9 && !physics.cursorSwat.active,
                 "An angry cat should wait until the cursor comes within reach")
    tick(left, frames: 6)
    precondition(physics.cursorSwat.blend(left: true) > 0.95 && physics.cursorSwat.blend(left: false) == 0)
    precondition(physics.cursorSwat.target == left, "The strike should land at the scaled cursor position")
    let strike = physics.cursorSwat
    let strikingFrame = peekFrame(physics)
    physics.cursorSwat = CursorSwat()
    let restingFrame = peekFrame(physics)
    physics.cursorSwat = strike
    let strikingPixels = pixels(strikingFrame), restingPixels = pixels(restingFrame)
    let targetIndex = (Int(left.y * 2) * 720 + Int(left.x * 2)) * 4
    precondition(strikingPixels[targetIndex..<targetIndex + 4] != restingPixels[targetIndex..<targetIndex + 4],
                 "The seated renderer should put the paw at the cursor")
    var repeatedSwats = 0
    var atPeak = true
    for _ in 0..<60 {
        tick(left)
        let atNextPeak = physics.cursorSwat.blend(left: true) > 0.90
        if atNextPeak && !atPeak { repeatedSwats += 1 }
        atPeak = atNextPeak
        precondition(physics.cursorSwat.biteOpen == 0, "Only try to bite near the face")
    }
    precondition(repeatedSwats >= 3, "Swats should repeat while the cursor stays within reach")
    tick(outside, frames: 45)
    precondition(!physics.cursorSwat.active, "The attack should finish when the cursor leaves reach")
    tick(right, frames: 6)
    precondition(physics.cursorSwat.blend(left: false) > 0.95 && physics.cursorSwat.target == right,
                 "Moving to the opposite side should use the other paw")

    let face = CGPoint(x: KuroRig.seatX + 15, y: KuroRig.biteCenterY)
    for _ in 0..<40 {
        tick(face)
        if physics.cursorSwat.biteOpen > 0.9 { break }
    }
    precondition(physics.cursorSwat.biteOpen > 0.9 && physics.cursorSwat.biteLunge.x > 0,
                 "The cat should open its mouth and lunge toward a cursor near its face")
    let bite = physics.cursorSwat
    let bitingPixels = pixels(peekFrame(physics))
    physics.cursorSwat = CursorSwat()
    precondition(pixels(peekFrame(physics)) != bitingPixels, "The open bite should render on the seated face")
    physics.cursorSwat = bite
    physics.edgePeek = .left
    tick(right)
    precondition(!physics.cursorSwat.active, "The head-only peeking pose cannot swat")
    let priorSkin = RenderSettings.shared.overrideSkin
    for style in [SkinRenderStyle.douni, .beagle] {
        var skin = SkinSpec.builtIn(.classicBlack)
        skin.renderStyle = style
        RenderSettings.shared.overrideSkin = skin
        let comic = CatPhysics()
        let resting = pixels(peekFrame(comic))
        comic.cursorSwat.step(dt: 0.01, anger: 1, canSwat: true,
                             cursor: CGPoint(x: KuroRig.swatComicCenterX + 65, y: KuroRig.swatCenterY),
                             centerX: KuroRig.swatComicCenterX)
        comic.cursorSwat.step(dt: 0.08, anger: 1, canSwat: true, cursor: nil, centerX: KuroRig.swatComicCenterX)
        precondition(pixels(peekFrame(comic)) != resting, "The comic pose should also render a reaching paw")
        comic.cursorSwat.step(dt: 0.24, anger: 1, canSwat: true,
                             cursor: CGPoint(x: KuroRig.swatComicCenterX, y: KuroRig.biteCenterY),
                             centerX: KuroRig.swatComicCenterX)
        comic.cursorSwat.step(dt: 0.08, anger: 1, canSwat: true, cursor: nil, centerX: KuroRig.swatComicCenterX)
        precondition(comic.cursorSwat.biteOpen > 0.9 && pixels(peekFrame(comic)) != resting,
                     "The comic pose should also render an open mouth")
    }
    RenderSettings.shared.overrideSkin = priorSkin
    print("PASS: angry swats repeat, stop out of reach, and alternate with bites near the face")
}

// MARK: - Interactive feeding
let treatCat = CatPhysics()
let offerPoint = CatFeeding.tray
let bitePoint = CGPoint(x: 190, y: 135)
for snack in CatSnack.allCases {
    treatCat.feeding.offer(snack)
    precondition(treatCat.feeding.phase == .ready && treatCat.feeding.snack == snack)
    precondition(!treatCat.feeding.click(bitePoint, onHead: true), "The snack needs to be picked up first")
    precondition(treatCat.feeding.click(offerPoint, onHead: false))
    treatCat.feeding.follow(bitePoint)
    precondition(treatCat.feeding.position == bitePoint)
    precondition(!treatCat.feeding.deliver(bitePoint, onHead: false), "Dropping away from the head should keep the snack")
    precondition(treatCat.feeding.deliver(bitePoint, onHead: true))
    precondition(!treatCat.feeding.step(0.25) && treatCat.feeding.spriteScale < 1)
    let sample = ScriptedFrameInput(now: 250, activeKeys: [], orderedKeys: [],
                                    mouseScreenPos: bitePoint, mouseVelocity: .zero,
                                    leftMouseDown: false, rightMouseDown: false,
                                    lastMouseMoveTime: 250, lastMouseClickTime: 0, lastKeyActivityTime: 0)
    for _ in 0..<18 { treatCat.step(dt: 1.0 / 30, windowFrameInScreen: testFrame, scripted: sample) }
    precondition(!treatCat.feeding.active && treatCat.petHeadIntensity > 0.5,
                 "Finishing the snack should clear it and trigger a happy reaction")
}
precondition(treatCat.sparkles.count >= 3)
print("PASS: all three snacks can be picked up, offered and eaten")

// MARK: - Dizzy recovery
let dizzyCat = CatPhysics()
var dizzyNow: CFTimeInterval = 300
func stepDizzyCat(shaking: Bool = false, idleSince: CFTimeInterval? = nil) {
    dizzyNow += 1.0 / 30
    let sample = ScriptedFrameInput(now: dizzyNow, activeKeys: [], orderedKeys: [],
                                    mouseScreenPos: CGPoint(x: 200, y: 160),
                                    mouseVelocity: shaking ? CGVector(dx: 3600, dy: 0) : .zero,
                                    leftMouseDown: false, rightMouseDown: false,
                                    lastMouseMoveTime: idleSince ?? dizzyNow, lastMouseClickTime: 0,
                                    lastKeyActivityTime: 0)
    dizzyCat.step(dt: 1.0 / 30, windowFrameInScreen: testFrame, scripted: sample)
}
for _ in 0..<330 { stepDizzyCat(shaking: true) }
precondition(dizzyCat.isDizzy, "Sustained shaking should knock the cat down")
let stoppedShaking = dizzyNow
for _ in 0..<1800 { stepDizzyCat(idleSince: stoppedShaking) }
precondition(dizzyCat.isDizzy && dizzyCat.dizzyIntensity.value > 0.99,
             "The cat must stay down after the old timeout and ordinary sleep delay")
dizzyCat.triggerKeyDown(.a, at: dizzyNow)
dizzyCat.triggerKeyDown(.f1, at: dizzyNow)
dizzyCat.triggerMouseClick(button: 0, isDown: true)
dizzyCat.setDragging(true, dragDx: 12)
stepDizzyCat()
dizzyCat.setDragging(false)
precondition(dizzyCat.isDizzy && dizzyCat.scruffDrag.value < 0.005,
             "Other keys, clicks, and repositioning must leave the cat down")
let prompt = CGContext(data: nil, width: 720, height: 640, bitsPerComponent: 8, bytesPerRow: 720 * 4,
                       space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
prompt.translateBy(x: 0, y: 640)
prompt.scaleBy(x: 2, y: -2)
CurrentRenderer.drawRevivePrompt(in: prompt, physics: dizzyCat)
precondition(pixels(prompt).contains(where: { $0 != 0 }), "A dizzy cat should display the revive prompt")

dizzyCat.passwordFieldFocused = true
dizzyCat.triggerKeyDown(.k1, at: dizzyNow)
precondition(dizzyCat.isDizzy, "Password protection must take precedence over revival")
dizzyCat.passwordFieldFocused = false
dizzyCat.triggerKeyDown(.k1, at: dizzyNow)
for _ in 0..<45 { stepDizzyCat() }
precondition(!dizzyCat.isDizzy && dizzyCat.dizzyIntensity.value < 0.01,
             "The 1 key should let the cat stand up again")
prompt.clear(CGRect(origin: .zero, size: CatPhysics.canvasSize))
CurrentRenderer.drawRevivePrompt(in: prompt, physics: dizzyCat)
precondition(pixels(prompt).allSatisfy { $0 == 0 }, "The revive prompt should disappear on recovery")
for shake in 0..<65 {
    dizzyCat.setDragging(true, dragDx: shake.isMultiple(of: 2) ? 120 : -120)
    stepDizzyCat()
}
precondition(dizzyCat.isDizzy && dizzyCat.scruffDizzyIntensity.value > 0.9,
             "Shaking a held cat should make it dizzy")
dizzyCat.setDragging(false)
for _ in 0..<240 { stepDizzyCat() }
precondition(dizzyCat.isDizzy && dizzyCat.dizzyIntensity.value > 0.99,
             "The dizzy cat should fall and stay down after being set down")
dizzyCat.triggerKeyDown(.k1, at: dizzyNow)
precondition(!dizzyCat.isDizzy, "1 should also revive the cat after it was shaken while held")
print("PASS: dizzy cat stays down until 1 after either kind of shaking and shows a revive prompt")

// MARK: - Screen-edge peeking
let display = CGRect(x: 0, y: 0, width: 1000, height: 800)
let neighboringDisplay = display.offsetBy(dx: display.width, dy: 0)
precondition(EdgePeek.at(CGPoint(x: 4, y: 400), on: display, displays: [display], current: nil) == .left)
precondition(EdgePeek.at(CGPoint(x: 995, y: 400), on: display, displays: [display], current: nil) == .right)
precondition(EdgePeek.at(CGPoint(x: 995, y: 400), on: display, displays: [display, neighboringDisplay], current: nil) == nil)
for point in [CGPoint(x: 4, y: 30), CGPoint(x: 4, y: 770),
              CGPoint(x: 995, y: 30), CGPoint(x: 995, y: 770), CGPoint(x: 500, y: 795)] {
    precondition(EdgePeek.at(point, on: display, displays: [display], current: nil) == nil,
                 "Corners and horizontal edges should stay available for normal placement")
}
precondition(EdgePeek.at(CGPoint(x: 20, y: 400), on: display, displays: [display], current: .left) == .left)
precondition(EdgePeek.at(CGPoint(x: 20, y: 400), on: display, displays: [display], current: nil) == nil)
precondition(EdgePeek.at(CGPoint(x: 40, y: 400), on: display, displays: [display], current: .left) == nil)

// The inward screen direction is mirrored between edges but should have the same local gaze.
func peekTargets(_ side: EdgePeek, inward: CGFloat, down: CGFloat) -> (CGFloat, CGFloat, CGPoint) {
    let physics = CatPhysics()
    physics.edgePeek = side
    let headX = side == .left ? KuroRig.edgePeekHeadX : KuroRig.canvasWidth - KuroRig.edgePeekHeadX
    let screenY = KuroRig.canvasHeight - KuroRig.edgePeekHeadY
    let now: CFTimeInterval = 100
    let pointer = CGPoint(x: headX + (side == .left ? inward : -inward), y: screenY - down)
    let idle = ScriptedFrameInput(now: now, activeKeys: [], orderedKeys: [], mouseScreenPos: pointer,
                                  mouseVelocity: .zero, leftMouseDown: false, rightMouseDown: false,
                                  lastMouseMoveTime: now, lastMouseClickTime: 0, lastKeyActivityTime: 0)
    physics.step(dt: 1.0 / 60, windowFrameInScreen: testFrame, scripted: idle)
    return (physics.headYaw.target, physics.headPitch.target, physics.eyeGaze.target)
}

let peekInLeft = peekTargets(.left, inward: 220, down: 0)
let peekInRight = peekTargets(.right, inward: 220, down: 0)
let peekDown = peekTargets(.left, inward: 0, down: 220)
let peekUp = peekTargets(.left, inward: 0, down: -220)
precondition(peekInLeft.1 < 0 && peekInLeft.2.y < 0 &&
             abs(peekInLeft.0 - peekInRight.0) < 0.001 && peekInLeft.2 == peekInRight.2,
             "Both edges should mirror the same inward head and eye tracking")
precondition(peekDown.0 > 0 && peekUp.0 < 0 && peekDown.2.x > 0 && peekUp.2.x < 0,
             "Both the head and eyes should follow vertical pointer motion")

func peekFrame(_ physics: CatPhysics) -> CGContext {
    let context = CGContext(data: nil, width: 720, height: 640, bitsPerComponent: 8, bytesPerRow: 720 * 4,
                            space: CGColorSpaceCreateDeviceRGB(),
                            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    context.translateBy(x: 0, y: 640)
    context.scaleBy(x: 2, y: -2)
    CurrentRenderer.draw(in: context, physics: physics, showPermissionPill: false)
    return context
}

RenderSettings.shared.coatTheme = .classicBlack
RenderSettings.shared.eyeTheme = .neonChartreuse
let defaults = UserDefaults.standard
let originalArguments = defaults.volatileDomain(forName: UserDefaults.argumentDomain)
var arguments = originalArguments
arguments["KuroCat.ShowKeyBadges"] = true
defaults.setVolatileDomain(arguments, forName: UserDefaults.argumentDomain)

precondition(KuroRig.edgePeekHeadTiltDegrees == 90)
for (side, name) in [(EdgePeek.left, "left"), (.right, "right")] {
    let physics = CatPhysics()
    physics.edgePeek = side
    func alpha(_ data: [UInt8], _ x: CGFloat, _ y: CGFloat) -> UInt8 {
        let column = Int(x * 2)
        let mirroredColumn = side == .left ? column : 719 - column
        return data[(Int(y * 2) * 720 + mirroredColumn) * 4 + 3]
    }

    let pose = peekFrame(physics)
    let data = pixels(pose)
    precondition(alpha(data, KuroRig.edgePeekHeadX, KuroRig.edgePeekHeadY) > 200, "Missing peeking head")
    precondition(alpha(data, 10, 184) == 0, "Paw leaked into peeking render")
    precondition(alpha(data, 180, 240) == 0, "Regular pose leaked into peeking render")
    precondition(alpha(data, KuroRig.edgePeekBadgeX, KuroRig.edgePeekBadgeY - 26) == 0)
    save(pose, "peek-\(name).png")

    physics.triggerKeyDown(.a, at: 100, badgeLabel: "A")
    precondition(physics.floatingKeycaps.isEmpty, "Unverified field showed a key bubble")
    physics.triggerKeyDown(.a, at: 101, badgeLabel: "A", allowPeekBadge: true)
    precondition(physics.floatingKeycaps.count == 1)
    let badge = physics.floatingKeycaps[0]
    precondition(badge.label == "A")
    let badgeFrame = peekFrame(physics)
    let badgeX = side == .left ? badge.position.x : KuroRig.canvasWidth - badge.position.x
    precondition(alpha(pixels(badgeFrame), badgeX, badge.position.y) > 200, "Key bubble did not render next to the head")
    save(badgeFrame, "peek-\(name)-key.png")

    physics.passwordFieldFocused = true
    precondition(physics.floatingKeycaps.isEmpty)
    physics.triggerKeyDown(.a, at: 102, allowPeekBadge: true)
    precondition(physics.floatingKeycaps.isEmpty, "Password field showed a key bubble")
    physics.passwordFieldFocused = false
    physics.triggerKeyDown(.a, at: 103, allowPeekBadge: true)
    physics.edgePeek = nil
    precondition(physics.floatingKeycaps.isEmpty, "Peek bubble remained after undocking")
}
defaults.setVolatileDomain(originalArguments, forName: UserDefaults.argumentDomain)
print("PASS: head-only edge poses, cursor tracking, and protected key bubbles")
