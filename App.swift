import UIKit
import WebKit
final class Files: NSObject, WKURLSchemeHandler {
  let root = Bundle.main.resourceURL!.appendingPathComponent("www")
  let mime = ["html":"text/html","js":"text/javascript","css":"text/css","png":"image/png","jpg":"image/jpeg","woff2":"font/woff2"]
  func webView(_ v: WKWebView, start t: WKURLSchemeTask) {
    let u = t.request.url!; let p = u.path == "/" || u.path.isEmpty ? "/index.html" : u.path
    let f = root.appendingPathComponent(p).standardizedFileURL
    guard f.path.hasPrefix(root.standardizedFileURL.path), let d = try? Data(contentsOf: f) else { t.didFailWithError(URLError(.fileDoesNotExist)); return }
    let r = HTTPURLResponse(url: u, statusCode: 200, httpVersion: "HTTP/1.1", headerFields: ["Content-Type": mime[f.pathExtension] ?? "application/octet-stream", "Content-Length": "\(d.count)", "Access-Control-Allow-Origin": "*"])!
    t.didReceive(r); t.didReceive(d); t.didFinish()
  }
  func webView(_ v: WKWebView, stop t: WKURLSchemeTask) {}
}
final class Game: UIViewController {
  let files = Files()
  override var prefersStatusBarHidden: Bool { true }
  override var prefersHomeIndicatorAutoHidden: Bool { true }
  override var preferredScreenEdgesDeferringSystemGestures: UIRectEdge { .all }
  override var supportedInterfaceOrientations: UIInterfaceOrientationMask { .landscape }
  override func loadView() {
    let c = WKWebViewConfiguration(); c.setURLSchemeHandler(files, forURLScheme: "barbaros"); c.allowsInlineMediaPlayback = true; c.mediaTypesRequiringUserActionForPlayback = []
    let w = WKWebView(frame: .zero, configuration: c); w.isOpaque = false; w.backgroundColor = UIColor(red: 0.04, green: 0.17, blue: 0.19, alpha: 1)
    w.scrollView.isScrollEnabled = false; w.scrollView.bounces = false; w.scrollView.contentInsetAdjustmentBehavior = .never
    view = w; w.load(URLRequest(url: URL(string: "barbaros://app/index.html")!))
  }
}
@main final class AppDelegate: UIResponder, UIApplicationDelegate {
  var window: UIWindow?
  func application(_ a: UIApplication, didFinishLaunchingWithOptions o: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
    a.isIdleTimerDisabled = true; let w = UIWindow(frame: UIScreen.main.bounds); w.rootViewController = Game(); w.makeKeyAndVisible(); window = w; return true
  }
}
