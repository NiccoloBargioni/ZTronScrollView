import UIKit
import SwiftUI
import ScrollArbitration
import ZTronScrollView

final class PagerViewController: UIViewController, UIScrollViewDelegate {
    private let recorder = SequenceRecorder()
    private lazy var scrollView = ArbitratedPagingScrollView(recorder: recorder)
    private var hostings: [UIHostingController<AnyView>] = []
    private var arbiters: [ReferenceScrollArbiter] = []
    private let pageIndexLabel = UILabel()
    private let countLabel = UILabel()
    private let lastLabel = UILabel()
    private let lineHost = UIView()
    private let clearButton = UIButton(type: .system)
    private var lineLabels: [UILabel] = []
    private var didApplyStartPage = false
    /// Pages 0-2 are stand-ins; page 3 is a real `ZTronScrollView` (`ZTronPage`).
    private let pageCount = 4
    private let ztronPage = 3
    private let ztronState = ZTronScrollState()
    private let ztronLabel = UILabel()
    private var ztronTimer: Timer?

    private var currentPage: Int {
        max(0, min(pageCount - 1, Int((scrollView.contentOffset.x / max(1, scrollView.bounds.width)).rounded())))
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground

        for i in 0..<pageCount {
            let arbiter = ReferenceScrollArbiter(pagingAxis: .horizontal, directionTolerance: 30,
                                                 coordinateSpaceName: "ScrollArbitration.page")
            arbiters.append(arbiter)
            let page = i == ztronPage
                ? AnyView(ZTronPage(index: i, arbiter: arbiter, recorder: recorder, state: ztronState))
                : AnyView(StandInPage(index: i, arbiter: arbiter, recorder: recorder))
            let host = UIHostingController(rootView: AnyView(page.environment(\.scrollArbiter, arbiter)))
            host.view.backgroundColor = [UIColor.systemYellow, .systemTeal, .systemPink, .systemGray][i].withAlphaComponent(0.2)
            addChild(host)
            scrollView.addSubview(host.view)
            host.didMove(toParent: self)
            hostings.append(host)
        }
        recorder.arbiters = arbiters
        recorder.ztronPage = ztronPage
        recorder.ztronOffset = { [ztronState] in ztronState.contentOffset }
        recorder.onChange = { [weak self] in self?.refreshLog() }

        scrollView.isPagingEnabled = true
        scrollView.delaysContentTouches = false
        scrollView.canCancelContentTouches = true
        scrollView.showsHorizontalScrollIndicator = false
        scrollView.showsVerticalScrollIndicator = false
        scrollView.bounces = true
        scrollView.delegate = self
        scrollView.pageViews = hostings.map(\.view)
        scrollView.arbiters = arbiters
        scrollView.pageIndex = { [weak self] in self?.currentPage ?? 0 }
        scrollView.accessibilityIdentifier = "pager"
        view.addSubview(scrollView)

        for (label, id) in [(pageIndexLabel, "pageIndex"), (countLabel, "log.count"), (lastLabel, "log.last"),
                            (ztronLabel, "z.state")] {
            label.accessibilityIdentifier = id
            label.isAccessibilityElement = true
            label.font = .monospacedSystemFont(ofSize: 9, weight: .regular)
            label.numberOfLines = 3
            view.addSubview(label)
        }
        lineHost.isUserInteractionEnabled = false
        view.addSubview(lineHost)
        clearButton.setTitle("clear", for: .normal)
        clearButton.accessibilityIdentifier = "log.clear"
        clearButton.addTarget(self, action: #selector(clearLog), for: .touchUpInside)
        view.addSubview(clearButton)
        refreshLog()
        // Cold readout of the ZTronScrollView state for the "no stuck pan state" checks (phase has no callback).
        ztronTimer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.refreshZTron() }
        }
    }

    private func refreshZTron() {
        let s = ztronState
        let text = String(format: "x=%.0f y=%.0f", s.contentOffset.x, s.contentOffset.y)
            + " phase=\(s.phase) trk=\(s.isTracking ? 1 : 0) drg=\(s.isDragging ? 1 : 0) dec=\(s.isDecelerating ? 1 : 0)"
        guard ztronLabel.accessibilityLabel != text else { return }
        ztronLabel.text = text
        ztronLabel.accessibilityLabel = text
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        let safe = view.safeAreaLayoutGuide.layoutFrame
        let footer: CGFloat = 80
        let pagerFrame = CGRect(x: safe.minX, y: safe.minY, width: safe.width, height: safe.height - footer)
        if scrollView.frame != pagerFrame {
            let index = didApplyStartPage ? currentPage : UserDefaults.standard.integer(forKey: "startPage")
            didApplyStartPage = true
            scrollView.frame = pagerFrame
            scrollView.contentSize = CGSize(width: pagerFrame.width * CGFloat(pageCount), height: pagerFrame.height)
            for (i, h) in hostings.enumerated() {
                h.view.frame = CGRect(x: CGFloat(i) * pagerFrame.width, y: 0, width: pagerFrame.width, height: pagerFrame.height)
            }
            scrollView.contentOffset = CGPoint(x: CGFloat(index) * pagerFrame.width, y: 0)
            refreshLog()  // the pageIndex label otherwise shows 0 after -startPage until the first record
        }
        let y = pagerFrame.maxY
        pageIndexLabel.frame = CGRect(x: safe.minX + 4, y: y, width: 60, height: 14)
        countLabel.frame = CGRect(x: safe.minX + 70, y: y, width: 60, height: 14)
        ztronLabel.frame = CGRect(x: safe.minX + 130, y: y, width: safe.width - 210, height: 14)
        clearButton.frame = CGRect(x: safe.maxX - 70, y: y - 4, width: 60, height: 24)
        lastLabel.frame = CGRect(x: safe.minX + 4, y: y + 16, width: safe.width - 8, height: 50)
        lineHost.frame = CGRect(x: safe.minX, y: y + 66, width: 1, height: 1)
    }

    @objc private func clearLog() {
        recorder.clear()
    }

    private func refreshLog() {
        pageIndexLabel.text = "\(currentPage)"
        pageIndexLabel.accessibilityLabel = "\(currentPage)"
        let records = recorder.records
        countLabel.text = "\(records.count)"
        countLabel.accessibilityLabel = "\(records.count)"
        let last = records.last.map(recorder.line) ?? ""
        lastLabel.text = last
        lastLabel.accessibilityLabel = last
        while lineLabels.count < records.count {
            let l = UILabel(frame: CGRect(x: 0, y: 0, width: 1, height: 1))
            l.isAccessibilityElement = true
            l.accessibilityIdentifier = "log.\(lineLabels.count + 1)"
            lineHost.addSubview(l)
            lineLabels.append(l)
        }
        for (i, l) in lineLabels.enumerated() {
            l.accessibilityLabel = i < records.count ? recorder.line(records[i]) : ""
            l.isHidden = i >= records.count
        }
    }

    // MARK: delegate

    func scrollViewDidScroll(_ scrollView: UIScrollView) {
        recorder.mutate { r in
            if scrollView.isDragging || scrollView.isDecelerating { r.pagerMoved = true }
            r.pageAfter = self.currentPage
        }
    }

    func scrollViewDidEndDecelerating(_ scrollView: UIScrollView) {
        recorder.mutate { $0.pageAfter = self.currentPage }
    }

    func scrollViewDidEndScrollingAnimation(_ scrollView: UIScrollView) {
        recorder.mutate { $0.pageAfter = self.currentPage }
    }
}
