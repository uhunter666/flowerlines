import UIKit

class ViewController: UIViewController {
    private var gameView: GameView!
    private var gameState: GameState!
    private var gameLogic: GameLogic!
    private var volumePanel: VolumeControlView?

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UIColor(hex: "#1a3a1a")
        setupGame()
        setupGameView()
        AudioManager.shared.setup()
        AdManager.shared.setup()

        // Pause rendering & audio when the app goes to background to save battery
        NotificationCenter.default.addObserver(self, selector: #selector(appDidEnterBackground),
                                               name: UIApplication.didEnterBackgroundNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(appWillEnterForeground),
                                               name: UIApplication.willEnterForegroundNotification, object: nil)
    }

    @objc private func appDidEnterBackground() {
        gameView.stopLoop()
        AudioManager.shared.pauseBGM()
    }

    @objc private func appWillEnterForeground() {
        gameView.startLoop()
        gameView.updateLoopState()
        gameView.setNeedsOneFrame()
        AudioManager.shared.resumeBGM()
    }

    private func setupGame() {
        gameState = GameState(highScore: ScoreStore.highScore)
        gameLogic = GameLogic(state: gameState)
        gameLogic.initGame()

        gameLogic.onGameOver    = { [weak self] in self?.handleGameOver() }
        gameLogic.onEliminateStart = { AudioManager.shared.playElim() }
        gameLogic.onMoveStart   = { AudioManager.shared.playMove() }
        gameLogic.onSelectSound = { AudioManager.shared.playSelect() }
    }

    private func setupGameView() {
        gameView = GameView()
        gameView.translatesAutoresizingMaskIntoConstraints = false
        gameView.gameState = gameState
        gameView.gameLogic = gameLogic
        view.addSubview(gameView)
        NSLayoutConstraint.activate([
            gameView.topAnchor.constraint(equalTo: view.topAnchor),
            gameView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            gameView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            gameView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
        ])

        gameView.onNewGame    = { [weak self] in self?.startNewGame() }
        gameView.onWatchAd    = { [weak self] in self?.watchAd() }
        gameView.onVolumeToggle = { [weak self] in self?.toggleVolumePanel() }
        gameView.startLoop()
    }

    // MARK: - Game Actions
    func startNewGame() {
        ScoreStore.highScore = gameState.highScore
        gameLogic.initGame()
    }

    func watchAd() {
        AdManager.shared.showRewardedAd(from: self) { [weak self] in
            guard let self = self else { return }
            let ts = CACurrentMediaTime() * 1000
            self.gameLogic.grantRainbowReward(ts: ts)
            self.gameView.setNeedsOneFrame()
        }
    }

    func handleGameOver() {
        ScoreStore.highScore = gameState.highScore
        AudioManager.shared.playGameOver()
    }

    // MARK: - Volume Panel
    func toggleVolumePanel() {
        if let panel = volumePanel {
            panel.removeFromSuperview()
            volumePanel = nil
        } else {
            showVolumePanel()
        }
    }

    func showVolumePanel() {
        let panel = VolumeControlView()
        panel.audio = AudioManager.shared
        panel.translatesAutoresizingMaskIntoConstraints = false
        panel.onClose = { [weak self] in self?.toggleVolumePanel() }
        panel.refreshSliders()
        view.addSubview(panel)
        NSLayoutConstraint.activate([
            panel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            panel.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            panel.widthAnchor.constraint(equalToConstant: 320),
        ])
        volumePanel = panel
    }

    override var preferredStatusBarStyle: UIStatusBarStyle { .lightContent }
    override var supportedInterfaceOrientations: UIInterfaceOrientationMask { .portrait }
    override var shouldAutorotate: Bool { false }

    override func viewWillTransition(to size: CGSize, with coordinator: UIViewControllerTransitionCoordinator) {
        super.viewWillTransition(to: size, with: coordinator)
        coordinator.animate(alongsideTransition: { _ in
            self.gameView.setNeedsLayout()
            self.gameView.layoutIfNeeded()
        })
    }
}
