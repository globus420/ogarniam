import AVFoundation
import Foundation
import UIKit

/// Otwarta baza produktow Open Food Facts. Wysylamy tylko wpisana nazwe albo kod kreskowy.
enum Food {
    private static let fields = "code,product_name,product_name_pl,brands,nutriments,serving_quantity,image_front_small_url"
    private static let session: URLSession = {
        let settings = URLSessionConfiguration.ephemeral
        settings.timeoutIntervalForRequest = 15
        // Baza prosi, zeby kazda aplikacja przedstawiala sie z nazwy
        settings.httpAdditionalHeaders = ["User-Agent": "Ogarniam/3.4 (iOS; https://github.com/globus420/ogarniam)"]
        return URLSession(configuration: settings)
    }()

    static func find(_ text: String, done: @escaping ([String: Any]) -> Void) {
        search("pl", text) { first in
            // Najpierw produkty sprzedawane w Polsce, a gdy ich brak, cala baza
            if let first = first, count(first) > 0 { return done(["ok": true, "json": first]) }
            search("world", text) { second in
                if let json = second ?? first { done(["ok": true, "json": json]) } else { done(["ok": false, "err": "net"]) }
            }
        }
    }

    private static func count(_ json: String) -> Int {
        let object = try? JSONSerialization.jsonObject(with: Data(json.utf8)) as? [String: Any]
        return (object?["products"] as? [Any])?.count ?? 0
    }

    private static func search(_ country: String, _ text: String, done: @escaping (String?) -> Void) {
        var parts = URLComponents(string: "https://\(country).openfoodfacts.org/cgi/search.pl")
        parts?.queryItems = [URLQueryItem(name: "search_terms", value: String(text.prefix(60))), URLQueryItem(name: "search_simple", value: "1"),
                             URLQueryItem(name: "action", value: "process"), URLQueryItem(name: "json", value: "1"),
                             URLQueryItem(name: "page_size", value: "24"), URLQueryItem(name: "fields", value: fields)]
        load(parts?.url) { status, json in done(status == 200 ? json : nil) }
    }

    static func code(_ code: String, done: @escaping ([String: Any]) -> Void) {
        guard (6...14).contains(code.count), code.allSatisfy({ $0.isASCII && $0.isNumber }) else { return done(["ok": false, "err": "code"]) }
        load(URL(string: "https://world.openfoodfacts.org/api/v2/product/\(code)?fields=\(fields)")) { status, json in
            // 404 z odpowiedzia oznacza, ze produktu nie ma w bazie
            if let json = json, status == 200 || status == 404 { done(["ok": true, "json": json]) } else { done(["ok": false, "err": "net"]) }
        }
    }

    private static func load(_ url: URL?, done: @escaping (Int, String?) -> Void) {
        guard let url = url else { return done(0, nil) }
        session.dataTask(with: url) { data, response, _ in
            let status = (response as? HTTPURLResponse)?.statusCode ?? 0
            let good = data.flatMap { ((try? JSONSerialization.jsonObject(with: $0)) as? [String: Any]) != nil ? String(data: $0, encoding: .utf8) : nil }
            DispatchQueue.main.async { done(status, good) }
        }.resume()
    }
}

/// Skaner kodow kreskowych. Obraz z aparatu nie jest zapisywany ani wysylany.
final class Scanner: UIViewController, AVCaptureMetadataOutputObjectsDelegate {
    private let capture = AVCaptureSession()
    private let queue = DispatchQueue(label: "ogarniam.skaner")
    private var preview: AVCaptureVideoPreviewLayer?
    private var done: (([String: Any]) -> Void)?
    private let frame = UIView()

    static func open(on screen: UIViewController, done: @escaping ([String: Any]) -> Void) {
        guard let camera = AVCaptureDevice.default(for: .video) else { return done(["ok": false, "err": "none"]) }
        AVCaptureDevice.requestAccess(for: .video) { allowed in
            DispatchQueue.main.async {
                guard allowed else { return done(["ok": false, "err": "camera"]) }
                let scanner = Scanner()
                guard scanner.prepare(camera) else { return done(["ok": false, "err": "none"]) }
                scanner.done = done
                scanner.modalPresentationStyle = .fullScreen
                screen.present(scanner, animated: true)
            }
        }
    }

    private func prepare(_ camera: AVCaptureDevice) -> Bool {
        let output = AVCaptureMetadataOutput()
        guard let input = try? AVCaptureDeviceInput(device: camera), capture.canAddInput(input), capture.canAddOutput(output) else { return false }
        capture.addInput(input)
        capture.addOutput(output)
        output.setMetadataObjectsDelegate(self, queue: .main)
        output.metadataObjectTypes = [.ean13, .ean8, .upce].filter { output.availableMetadataObjectTypes.contains($0) }
        return true
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
        let layer = AVCaptureVideoPreviewLayer(session: capture)
        layer.videoGravity = .resizeAspectFill
        view.layer.addSublayer(layer)
        preview = layer

        frame.layer.borderColor = UIColor.white.cgColor
        frame.layer.borderWidth = 3
        frame.layer.cornerRadius = 22
        let label = UILabel()
        label.text = "Nakieruj aparat na kod kreskowy"
        label.textColor = .white
        label.font = .preferredFont(forTextStyle: .headline)
        label.textAlignment = .center
        label.numberOfLines = 0
        let cancel = button("Anuluj", "xmark") { [weak self] in self?.finish(["ok": false]) }
        let light = button("Latarka", "bolt.fill") { Scanner.toggleLight() }
        let row = UIStackView(arrangedSubviews: [cancel, light])
        row.spacing = 14
        row.distribution = .fillEqually
        for item in [frame, label, row] {
            item.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview(item)
        }
        NSLayoutConstraint.activate([
            frame.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            frame.centerYAnchor.constraint(equalTo: view.centerYAnchor, constant: -30),
            frame.widthAnchor.constraint(equalTo: view.widthAnchor, multiplier: 0.8),
            frame.heightAnchor.constraint(equalToConstant: 170),
            label.topAnchor.constraint(equalTo: frame.bottomAnchor, constant: 22),
            label.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),
            label.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24),
            row.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            row.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20),
            row.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -16),
            row.heightAnchor.constraint(equalToConstant: 54)
        ])
    }

    private func button(_ title: String, _ icon: String, _ action: @escaping () -> Void) -> UIButton {
        var look = UIButton.Configuration.filled()
        look.title = title
        look.image = UIImage(systemName: icon)
        look.imagePadding = 8
        look.cornerStyle = .capsule
        look.baseBackgroundColor = UIColor.white.withAlphaComponent(0.2)
        look.baseForegroundColor = .white
        return UIButton(configuration: look, primaryAction: UIAction { _ in action() })
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        preview?.frame = view.bounds
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        queue.async { self.capture.startRunning() }
    }

    override var prefersStatusBarHidden: Bool { true }
    override var supportedInterfaceOrientations: UIInterfaceOrientationMask { .portrait }

    private static func toggleLight() {
        guard let camera = AVCaptureDevice.default(for: .video), camera.hasTorch, (try? camera.lockForConfiguration()) != nil else { return }
        camera.torchMode = camera.torchMode == .on ? .off : .on
        camera.unlockForConfiguration()
    }

    func metadataOutput(_ output: AVCaptureMetadataOutput, didOutput metadataObjects: [AVMetadataObject], from connection: AVCaptureConnection) {
        guard let code = (metadataObjects.first as? AVMetadataMachineReadableCodeObject)?.stringValue, code.allSatisfy(\.isNumber) else { return }
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        finish(["ok": true, "code": code])
    }

    private func finish(_ result: [String: Any]) {
        guard let answer = done else { return }
        done = nil
        queue.async { self.capture.stopRunning() }
        dismiss(animated: true) { answer(result) }
    }
}
