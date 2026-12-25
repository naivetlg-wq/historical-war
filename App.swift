import UIKit
import WebKit
import AVFoundation
final class Files: NSObject, WKURLSchemeHandler {
  let root = Bundle.main.resourceURL!.appendingPathComponent("www")
  let mime = ["html":"text/html","js":"text/javascript","css":"text/css","png":"image/png","jpg":"image/jpeg","webp":"image/webp","woff2":"font/woff2","mp3":"audio/mpeg"]
  func webView(_ v: WKWebView, start t: WKURLSchemeTask) {
    let u = t.request.url!; let p = u.path == "/" || u.path.isEmpty ? "/index.html" : u.path
    let f = root.appendingPathComponent(p).standardizedFileURL
    guard f.path.hasPrefix(root.standardizedFileURL.path), let d = try? Data(contentsOf: f) else { t.didFailWithError(URLError(.fileDoesNotExist)); return }
    let r = HTTPURLResponse(url: u, statusCode: 200, httpVersion: "HTTP/1.1", headerFields: ["Content-Type": mime[f.pathExtension] ?? "application/octet-stream", "Content-Length": "\(d.count)", "Access-Control-Allow-Origin": "*"])!
    t.didReceive(r); t.didReceive(d); t.didFinish()
  }
  func webView(_ v: WKWebView, stop t: WKURLSchemeTask) {}
}
// sayfadan gelen durum ve hata bildirimleri: ekranda gösterilir, dosyaya yazılır
let bridge = """
(function(){var p=function(t,m){try{webkit.messageHandlers.durum.postMessage(t+': '+m)}catch(e){}};
var box=function(m){var d=document.getElementById('hata');if(!d){d=document.createElement('div');d.id='hata';d.style.cssText='position:fixed;left:60px;right:60px;bottom:10px;z-index:99;background:#7a1c16;color:#fff;font:14px sans-serif;padding:10px;border-radius:8px;white-space:pre-wrap';(document.body||document.documentElement).appendChild(d);d.onclick=function(){d.remove()}}d.textContent='Hata (ekran goruntusunu gonder): '+m};
addEventListener('error',function(e){var m=e.message?(e.message+' @'+(e.filename||'').split('/').pop()+':'+e.lineno):('yuklenemedi '+((e.target&&(e.target.src||e.target.href))||''));p('HATA',m);box(m)},true);
addEventListener('unhandledrejection',function(e){var r=e.reason;var m=String(r&&(r.stack||r.message)||r);if(/audio device|InvalidStateError|NotAllowedError|AbortError/.test(String(r))){p('SES',m);return}p('HATA',m);box(m)});
var n=0,t=setInterval(function(){if(document.getElementById('yn')){p('HAZIR',innerWidth+'x'+innerHeight);clearInterval(t)}else if(++n>240)clearInterval(t)},250)})();
"""
final class Game: UIViewController, WKScriptMessageHandler, WKNavigationDelegate {
  let files = Files()
  var web: WKWebView!
  var crashes = 0
  override var prefersStatusBarHidden: Bool { true }
  override var prefersHomeIndicatorAutoHidden: Bool { true }
  override var preferredScreenEdgesDeferringSystemGestures: UIRectEdge { .all }
  override var supportedInterfaceOrientations: UIInterfaceOrientationMask { .landscape }
  func note(_ m: String) {
    NSLog("BARBAROS %@", m)
    let f = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("durum.txt")
    let old = (try? String(contentsOf: f, encoding: .utf8)) ?? ""
    try? (String(old.suffix(4000)) + m + "\n").write(to: f, atomically: true, encoding: .utf8)
  }
  func fail(_ m: String) {
    note("HATA: " + m)
    let l = UILabel(frame: view.bounds.insetBy(dx: 50, dy: 30)); l.autoresizingMask = [.flexibleWidth, .flexibleHeight]
    l.numberOfLines = 0; l.textColor = .white; l.textAlignment = .center; l.text = "Barbaros açılamadı. Bu ekranın görüntüsünü gönder:\n" + m; view.addSubview(l)
  }
  override func viewDidLoad() {
    super.viewDidLoad()
    view.backgroundColor = UIColor(red: 0.04, green: 0.17, blue: 0.19, alpha: 1)
    let c = WKWebViewConfiguration()
    c.setURLSchemeHandler(files, forURLScheme: "barbaros")
    c.allowsInlineMediaPlayback = true
    c.mediaTypesRequiringUserActionForPlayback = []
    c.userContentController.add(self, name: "durum")
    c.userContentController.addUserScript(WKUserScript(source: bridge, injectionTime: .atDocumentStart, forMainFrameOnly: true))
    web = WKWebView(frame: view.bounds, configuration: c)
    web.autoresizingMask = [.flexibleWidth, .flexibleHeight]
    web.isOpaque = false
    web.backgroundColor = .clear
    web.navigationDelegate = self
    web.scrollView.isScrollEnabled = false
    web.scrollView.bounces = false
    web.scrollView.contentInsetAdjustmentBehavior = .never
    view.addSubview(web)
    note("ACILDI: iOS " + UIDevice.current.systemVersion)
    web.load(URLRequest(url: URL(string: "barbaros://app/index.html")!))
  }
  func userContentController(_ c: WKUserContentController, didReceive m: WKScriptMessage) { note("\(m.body)") }
  func webView(_ w: WKWebView, didFailProvisionalNavigation n: WKNavigation!, withError e: Error) { fail(e.localizedDescription) }
  func webView(_ w: WKWebView, didFail n: WKNavigation!, withError e: Error) { fail(e.localizedDescription) }
  // bellek yetmezse sayfa kapanır: düşük görüntü ayarıyla yeniden aç
  func webViewWebContentProcessDidTerminate(_ w: WKWebView) {
    crashes += 1; note("COKTU \(crashes)")
    if crashes > 2 { fail("Telefonun belleği yetmedi."); return }
    w.configuration.userContentController.addUserScript(WKUserScript(source: "try{localStorage.setItem('barq','dusuk')}catch(e){}", injectionTime: .atDocumentStart, forMainFrameOnly: true))
    w.load(URLRequest(url: URL(string: "barbaros://app/index.html")!))
  }
}
@objc(SceneDelegate) final class SceneDelegate: UIResponder, UIWindowSceneDelegate {
  var window: UIWindow?
  // öne gelince ses aygıtını geri al
  func sceneDidBecomeActive(_ scene: UIScene) {
    try? AVAudioSession.sharedInstance().setCategory(.playback)
    try? AVAudioSession.sharedInstance().setActive(true)
  }
  func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options: UIScene.ConnectionOptions) {
    guard let s = scene as? UIWindowScene else { return }
    UIApplication.shared.isIdleTimerDisabled = true
    let w = UIWindow(windowScene: s); w.rootViewController = Game(); window = w; w.makeKeyAndVisible()
  }
}
@main final class AppDelegate: UIResponder, UIApplicationDelegate {
  func application(_ a: UIApplication, didFinishLaunchingWithOptions o: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
    try? AVAudioSession.sharedInstance().setCategory(.playback); return true
  }
  func application(_ a: UIApplication, configurationForConnecting s: UISceneSession, options: UIScene.ConnectionOptions) -> UISceneConfiguration {
    let c = UISceneConfiguration(name: "Oyun", sessionRole: s.role); c.delegateClass = SceneDelegate.self; return c
  }
}
