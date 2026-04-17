import UIKit
import GoogleMobileAds

/// Presents Google Mobile Ads rewarded ads. The reward callback fires ONLY when the
/// user watches the ad to completion; skipping or dismissing early yields no reward.
class AdManager: NSObject, FullScreenContentDelegate {
    static let shared = AdManager()

    // Google-provided rewarded test ad unit — replace before App Store submission
    private let adUnitID = "ca-app-pub-3940256099942544/1712485313"

    private var rewardedAd: RewardedAd?
    private var onReward: (() -> Void)?

    private override init() {}

    func setup() { loadAd() }

    func loadAd() {
        RewardedAd.load(with: adUnitID, request: Request()) { [weak self] ad, error in
            if let error = error {
                print("[Ad] Load failed: \(error)")
                return
            }
            self?.rewardedAd = ad
            self?.rewardedAd?.fullScreenContentDelegate = self
        }
    }

    /// Presents the rewarded ad. `onReward` fires only after full-watch completion.
    /// If no ad is ready yet, the callback is NOT called (user will see no effect —
    /// this keeps the reward invariant: no ad watched, no reward granted).
    func showRewardedAd(from vc: UIViewController, onReward: @escaping () -> Void) {
        guard let ad = rewardedAd else {
            print("[Ad] No ad ready; triggering reload")
            loadAd()
            return
        }
        self.onReward = onReward
        ad.present(from: vc) { [weak self] in
            // Fires when the user earns the reward (finished watching)
            let cb = self?.onReward
            self?.onReward = nil
            cb?()
        }
    }

    // MARK: - GADFullScreenContentDelegate
    func adDidDismissFullScreenContent(_ ad: FullScreenPresentingAd) {
        // If the reward callback never fired, the user dismissed without earning — drop it
        onReward = nil
        loadAd()
    }

    func ad(_ ad: FullScreenPresentingAd, didFailToPresentFullScreenContentWithError error: Error) {
        onReward = nil
        loadAd()
    }
}
